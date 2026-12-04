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
    var onPicked: ((String, String, Int, Data?) -> Void)?     // name, mime, size, thumbnail
    var onPickFailed: (() -> Void)?
    var onPopup: ((WKWebView?) -> Void)?       // Google sign-in opens a popup window: it must be a real window
    var currentURL: String? { web.url?.absoluteString }
    private var loggedIn: Bool?
    private var falseCount = 0
    private var busy = false
    private var timer: Timer?
    private var isPollingSignIn = false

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

    func send(_ text: String, uploadWait: Int = 0) {
        let args: [Any] = [text, uploadWait]
        guard let d = try? JSONSerialization.data(withJSONObject: args), let arr = String(data: d, encoding: .utf8) else { return }
        busy = true
        web.evaluateJavaScript("runa.send.apply(null, \(arr))", completionHandler: nil)
    }

    func pickFile() {
        web.evaluateJavaScript("window.runa ? runa.pickFile() : false") { [weak self] r, _ in
            if (r as? Bool) != true { self?.onPickFailed?() } }
    }

    func reload() { if web.url != nil { web.reload() } else { load(WebBridge.chatURL) } }

    func stop() { busy = false; web.evaluateJavaScript("runa.stop()", completionHandler: nil) }

/// While Safari is showing the Google sign-in, repeatedly (re)loads chat.deepseek.com in the
    /// app's own hidden WKWebView and asks the page itself whether it is signed in. This is more
    /// reliable than guessing from cookies: some sites keep their session in localStorage, which
    /// Safari and WKWebView do NOT share, even though they share the system cookie store.
    private var signInPollTimer: Timer?

    func pollForSignedIn(timeout: TimeInterval = 180, tick: ((String) -> Void)? = nil, found: @escaping () -> Void) {
        signInPollTimer?.invalidate()
        isPollingSignIn = true
        let deadline = Date().addingTimeInterval(timeout)
        var checking = false
        signInPollTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { [weak self] t in
            guard let s = self else { t.invalidate(); return }
            if Date() > deadline { t.invalidate(); s.isPollingSignIn = false; tick?("время ожидания истекло"); return }
            guard !checking else { return }
            checking = true
            if s.web.isLoading {
                tick?("страница ещё грузится")
                checking = false; return
            }
            s.web.evaluateJavaScript("window.runa ? runa.loggedIn() : null") { r, err in
                checking = false
                if let err = err { tick?("ошибка JS: \(err.localizedDescription)"); return }
                if (r as? Bool) == true {
                    t.invalidate(); s.isPollingSignIn = false; tick?("сайт подтвердил вход"); found()
                } else {
                    tick?("пока не вошли (ответ: \(String(describing: r)))")
                    s.load(WebBridge.chatURL)       // reload: a fresh cookie only takes effect on next load
                }
            }
        }
        load(WebBridge.chatURL)
    }

    func stopPollingForSignedIn() { signInPollTimer?.invalidate(); signInPollTimer = nil; isPollingSignIn = false }

    func logout(_ done: @escaping () -> Void) {
        WKWebsiteDataStore.default().removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(),
                                                modifiedSince: Date(timeIntervalSince1970: 0)) {
            self.loggedIn = nil; self.falseCount = 0; done() }
    }

    private func check() {
        guard !busy, !web.isLoading, !isPollingSignIn else { return }
        web.evaluateJavaScript("window.runa ? runa.loggedIn() : null") { [weak self] r, _ in
            guard let s = self, let ok = r as? Bool else { return }      // null / error = unknown, keep current state
            if ok {
                s.falseCount = 0
                if s.loggedIn != true { s.loggedIn = true; s.onLogin?(true) }
                s.keepCookies()
            } else {
                s.falseCount += 1
                if s.falseCount >= 4, s.loggedIn != false { s.loggedIn = false; s.onLogin?(false) }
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
        case "picked":
            let thumb = (b["thumb"] as? String).flatMap { Data(base64Encoded: $0) }
            onPicked?((b["name"] as? String) ?? "файл", (b["mime"] as? String) ?? "", (b["size"] as? Int) ?? 0, thumb)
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
      // The site's own file input does the real upload (works on iOS 12 too).
      // We only listen to learn what was picked, so the app can show a preview.
      document.addEventListener('change', function (e) {
        var t = e.target;
        if (!t || t.type !== 'file' || !t.files || !t.files.length) return;
        var f = t.files[0];
        var info = { t: 'picked', name: f.name, size: f.size, mime: f.type || '' };
        if (/^image\//.test(f.type) && window.FileReader) {
          var fr = new FileReader();
          fr.onerror = function () { post(info); };
          fr.onload = function () {
            var img = new Image();
            img.onerror = function () { post(info); };
            img.onload = function () {
              var k = Math.min(1, 480 / Math.max(img.width, img.height)), c = document.createElement('canvas');
              c.width = Math.max(1, Math.round(img.width * k)); c.height = Math.max(1, Math.round(img.height * k));
              c.getContext('2d').drawImage(img, 0, 0, c.width, c.height);
              info.thumb = c.toDataURL('image/jpeg', 0.6).split(',')[1];
              post(info);
            };
            img.src = fr.result;
          };
          fr.readAsDataURL(f);
        } else post(info);
      }, true);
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
        pickFile: function () {          // opens the system chooser (Photos / Camera / Files) through the site's own input
          var inp = document.querySelector('input[type=file]');
          if (!inp) return false;
          inp.click(); return true;
        },
        send: function (text, wait) {
          clearInterval(timer);
          var t0 = Date.now(), stable = 0, lastCount = -1;
          // wait until the page (and an opened old chat) has finished rendering
          timer = setInterval(function () {
            var ta = document.querySelector('textarea'), n = document.querySelectorAll(S.msg).length;
            stable = (n === lastCount) ? stable + 1 : 0; lastCount = n;
            if (ta && stable >= 3) {
              clearInterval(timer);
              if (wait) setTimeout(function () { go(document.querySelector('textarea') || ta, text, n); }, wait);
              else go(ta, text, n);
            }
            else if (Date.now() - t0 > 15000) { clearInterval(timer); post({ t: 'error', m: 'Поле ввода не найдено. Проверьте вход в аккаунт.' }); }
          }, 250);
        }
      };
    })();
    """#
}
