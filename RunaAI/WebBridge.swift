import UIKit
import WebKit

/// Drives the DeepSeek web app (chat.deepseek.com) inside a WKWebView. No API involved.
/// Site-specific selectors live in the JS block at the bottom: adjust them if the site layout changes.
final class WebBridge: NSObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    static let chatURL = "https://chat.deepseek.com/"
    static let signInURL = "https://chat.deepseek.com/sign_in"
    static let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1"

    let web: WKWebView
    var autoGoogle = false
    var onLogin: ((Bool) -> Void)?
    var onText: ((String) -> Void)?
    var onDone: ((String?) -> Void)?
    var onPopup: ((WKWebView?) -> Void)?       // Google sign-in opens a popup window: it must be a real window
    var currentURL: String? { web.url?.absoluteString }
    private var loggedIn: Bool?
    private var falseCount = 0
    private var busy = false
    private var timer: Timer?

    override init() {
        let c = WKWebViewConfiguration()
        c.websiteDataStore = WKWebsiteDataStore.default()   // persistent cookies = stay signed in
        web = WKWebView(frame: .zero, configuration: c)
        super.init()
        let ucc = web.configuration.userContentController
        ucc.addUserScript(WKUserScript(source: WebBridge.js, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        ucc.add(self, name: "bridge")
        web.customUserAgent = WebBridge.userAgent
        web.navigationDelegate = self; web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = true
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in self?.check() }
    }

    func load(_ url: String) { if let u = URL(string: url) { web.load(URLRequest(url: u)) } }

    func send(_ text: String, attachment: [String: String]? = nil) {
        let args: [Any] = [text, attachment ?? NSNull()]
        guard let d = try? JSONSerialization.data(withJSONObject: args), let arr = String(data: d, encoding: .utf8) else { return }
        busy = true
        web.evaluateJavaScript("runa.send.apply(null, \(arr))", completionHandler: nil)
    }

    func stop() { busy = false; web.evaluateJavaScript("runa.stop()", completionHandler: nil) }

    func logout(_ done: @escaping () -> Void) {
        WKWebsiteDataStore.default().removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
                                                modifiedSince: Date(timeIntervalSince1970: 0)) {
            self.loggedIn = nil; self.falseCount = 0; done() }
    }

    private func check() {
        guard !busy, !web.isLoading else { return }
        web.evaluateJavaScript("window.runa ? runa.loggedIn() : null") { [weak self] r, _ in
            guard let s = self, let ok = r as? Bool else { return }      // null / error = unknown, keep current state
            if ok {
                s.falseCount = 0
                if s.loggedIn != true { s.loggedIn = true; s.onLogin?(true) }
                s.keepCookies()
            } else {
                s.falseCount += 1
                if s.falseCount >= 2, s.loggedIn != false { s.loggedIn = false; s.onLogin?(false) }
            }
        }
    }

    private var lastCookieSave = Date(timeIntervalSince1970: 0)
    /// WKWebView drops session-only cookies when the app is killed: give them a 30-day expiry.
    private func keepCookies() {
        guard Date().timeIntervalSince(lastCookieSave) > 60 else { return }
        lastCookieSave = Date()
        let store = web.configuration.websiteDataStore.httpCookieStore
        store.getAllCookies { cookies in
            for c in cookies where c.isSessionOnly && c.domain.contains("deepseek") {
                var p = c.properties ?? [:]
                p[.expires] = Date().addingTimeInterval(60 * 60 * 24 * 30)
                p.removeValue(forKey: .discard)
                if let n = HTTPCookie(properties: p) { store.setCookie(n, completionHandler: nil) }
            }
        }
    }

    // MARK: delegates
    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        guard let b = m.body as? [String: Any], let t = b["t"] as? String else { return }
        switch t {
        case "text": onText?((b["m"] as? String) ?? "")
        case "done": busy = false; onDone?(nil)
        case "error": busy = false; onDone?((b["m"] as? String) ?? "Ошибка")
        default: break
        }
    }

    func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
        guard autoGoogle, w === web, w.url?.absoluteString.contains("sign_in") == true else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            guard let s = self, s.autoGoogle else { return }
            s.autoGoogle = false            // one attempt only: repeated clicks restarted the Google sign-in
            s.web.evaluateJavaScript("runa.clickGoogle()", completionHandler: nil)
        }
    }

    // Google sign-in uses window.open + postMessage: the popup must be a real web view that keeps its opener.
    func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction,
                 windowFeatures f: WKWindowFeatures) -> WKWebView? {
        autoGoogle = false
        let p = WKWebView(frame: .zero, configuration: c)
        p.customUserAgent = WebBridge.userAgent
        p.navigationDelegate = self; p.uiDelegate = self
        onPopup?(p)
        return p
    }

    func webViewDidClose(_ w: WKWebView) { if w !== web { onPopup?(nil) } }

    // MARK: injected JS
    static let js = #"""
    (function () {
      var S = { msg: '.ds-markdown' };            // selector of assistant answers
      var UPLOAD_WAIT = 4500;                     // ms to wait for an attached image to finish uploading
      function attach(a) {
        try {
          var inp = document.querySelector('input[type=file]');
          if (!inp) return false;
          var bin = atob(a.data), arr = new Uint8Array(bin.length);
          for (var i = 0; i < bin.length; i++) arr[i] = bin.charCodeAt(i);
          var dt = new DataTransfer();
          dt.items.add(new File([arr], a.name, { type: a.type }));
          inp.files = dt.files;
          inp.dispatchEvent(new Event('change', { bubbles: true }));
          return true;
        } catch (e) { return false; }
      }
      var timer = null;
      function post(o) { try { window.webkit.messageHandlers.bridge.postMessage(o); } catch (e) {} }
      function sendButton(ta) {
        var p = ta;
        for (var i = 0; i < 5 && p; i++) {
          p = p.parentElement; if (!p) break;
          var bs = p.querySelectorAll('[role=button]');
          if (bs.length) return bs[bs.length - 1];
        }
        return null;
      }
      function go(ta, text, base) {
        var last = '', idle = 0, start = Date.now();
        var setter = Object.getOwnPropertyDescriptor(HTMLTextAreaElement.prototype, 'value').set;
        setter.call(ta, text);
        ta.dispatchEvent(new Event('input', { bubbles: true }));
        setTimeout(function () {
          var b = sendButton(ta);
          if (b) b.click();
          else ta.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', code: 'Enter', keyCode: 13, which: 13, bubbles: true }));
          clearInterval(timer);
          timer = setInterval(function () {
            var m = document.querySelectorAll(S.msg);
            if (m.length > base) {
              var t = m[m.length - 1].innerText || '';
              if (t !== last) { last = t; idle = 0; post({ t: 'text', m: t }); }
              else if (t.length && ++idle >= 10) { clearInterval(timer); post({ t: 'done' }); }
            } else if (Date.now() - start > 90000) { clearInterval(timer); post({ t: 'error', m: 'Сайт не ответил' }); }
          }, 400);
        }, 200);
      }
      window.runa = {
        loggedIn: function () {
          if (/sign_in|login|register/i.test(location.pathname)) return false;   // definitely signed out
          if (document.querySelector('textarea')) return true;
          try { if (localStorage.getItem('userToken')) return true; } catch (e) {}
          return null;                                                          // unknown: do not change state
        },
        clickGoogle: function () {
          var els = [].slice.call(document.querySelectorAll('button,[role=button],a,div')).filter(function (e) {
            var t = e.textContent || ''; return /google/i.test(t) && t.length < 40 && e.children.length < 5; });
          if (els.length) { els[els.length - 1].click(); return true; } return false;
        },
        stop: function () { clearInterval(timer); },
        send: function (text, img) {
          clearInterval(timer);
          var t0 = Date.now(), stable = 0, lastCount = -1;
          // wait until the page (and an opened old chat) has finished rendering
          timer = setInterval(function () {
            var ta = document.querySelector('textarea'), n = document.querySelectorAll(S.msg).length;
            stable = (n === lastCount) ? stable + 1 : 0; lastCount = n;
            if (ta && stable >= 3) {
              clearInterval(timer);
              if (img) {
                if (!attach(img)) { post({ t: 'error', m: 'Не удалось прикрепить файл: на странице нет поля загрузки (нужен iOS 14.5+).' }); return; }
                setTimeout(function () { go(document.querySelector('textarea') || ta, text, n); }, Math.min(15000, UPLOAD_WAIT + img.data.length / 300));
              } else go(ta, text, n);
            }
            else if (Date.now() - t0 > 15000) { clearInterval(timer); post({ t: 'error', m: 'Поле ввода не найдено. Проверьте вход в аккаунт.' }); }
          }, 250);
        }
      };
    })();
    """#
}
