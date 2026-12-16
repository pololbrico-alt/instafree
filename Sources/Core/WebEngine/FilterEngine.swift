import Foundation

/// Generates modular, reversible CSS and JavaScript adaptations for Instagram Web.
enum FilterEngine {
    static let messageHandlerName = "instafreeEvent"

    /// Always injected `.atDocumentStart` (even in Mode Brut) to guarantee zero white flashbang.
    static func antiFlashbangScript() -> String {
        """
        (function() {
          if (document.getElementById('instafree-dark-base')) return;
          var style = document.createElement('style');
          style.id = 'instafree-dark-base';
          style.textContent = 'html, body { background-color: #080808 !important; color-scheme: dark !important; }';
          (document.head || document.documentElement).appendChild(style);
        })();
        """
    }

    /// Generates the dynamic filter script reflecting current `AppPreferences`.
    static func buildFilterScript(preferences: FilterSnapshot) -> String {
        if preferences.rawModeKillSwitch {
            return """
            (function() {
              window.__instafreeFiltersActive = false;
              var st = document.getElementById('instafree-filter-style');
              if (st) st.remove();
              document.querySelectorAll('[data-instafree-hidden]').forEach(function(el) {
                el.style.removeProperty('display');
                el.removeAttribute('data-instafree-hidden');
              });
              if (document.documentElement) document.documentElement.style.removeProperty('overscroll-behavior-y');
              if (document.body) document.body.style.removeProperty('overscroll-behavior-y');
            })();
            """
        }

        var cssRules: [String] = []
        if preferences.blockReelsAndLockSharedVideoScroll {
            cssRules.append("""
            a[href="/reels/"], a[href^="/reels/"] { display: none !important; }
            """)
        }
        if preferences.hideWebNavigationAndAppPrompts {
            cssRules.append("""
            a[href^="instagram://"], a[href*="apps.apple.com"], [data-instafree-hidden="nav"], [data-instafree-hidden="prompt"] { display: none !important; }
            """)
        }
        if preferences.reduceSponsoredAndSuggestions {
            cssRules.append("""
            [data-instafree-hidden="sponsored"], [data-instafree-hidden="suggested"] { display: none !important; }
            """)
        }
        if preferences.hideLikeAndViewCounts {
            cssRules.append("""
            a[href$="/liked_by/"], [data-instafree-hidden="count"] { display: none !important; }
            """)
        }
        if preferences.hideStoriesBar {
            cssRules.append("""
            [data-instafree-hidden="stories"] { display: none !important; }
            """)
        }

        let cssJoined = cssRules.joined(separator: "\n")
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "`", with: "\\`")

        let cfgJSON = """
        {
          hideNavAndPrompts: \(preferences.hideWebNavigationAndAppPrompts),
          blockReels: \(preferences.blockReelsAndLockSharedVideoScroll),
          reduceSponsored: \(preferences.reduceSponsoredAndSuggestions),
          hideCounts: \(preferences.hideLikeAndViewCounts),
          hideStories: \(preferences.hideStoriesBar),
          disableAutoplay: \(preferences.disableVideoAutoplay)
        }
        """

        return """
        (function() {
          window.__instafreeFiltersActive = true;
          window.__instafreeConfig = \(cfgJSON);

          function applyCSS() {
            var existing = document.getElementById('instafree-filter-style');
            if (!existing) {
              existing = document.createElement('style');
              existing.id = 'instafree-filter-style';
              (document.head || document.documentElement).appendChild(existing);
            }
            existing.textContent = `\(cssJoined)`;
          }

          function notifyNative(type, payload) {
            try {
              if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.\(messageHandlerName)) {
                window.webkit.messageHandlers.\(messageHandlerName).postMessage(Object.assign({ type: type }, payload || {}));
              }
            } catch (_) {}
          }

          function isInfiniteReelsPath(path) {
            return path === '/reels' || path.indexOf('/reels/') === 0;
          }

          function isSingleReelPath(path) {
            return path.indexOf('/reel/') === 0 && path.length > 6;
          }

          function guardReelsRoute() {
            if (!window.__instafreeConfig.blockReels) return;
            var path = window.location.pathname.toLowerCase();
            if (isInfiniteReelsPath(path)) {
              notifyNative('reelsBlocked', { path: path });
              window.location.replace('https://www.instagram.com/');
            } else if (isSingleReelPath(path)) {
              lockSingleReelScroll();
            }
          }

          function lockSingleReelScroll() {
            if (document.documentElement) {
              document.documentElement.style.overscrollBehaviorY = 'none';
            }
            if (document.body) {
              document.body.style.overscrollBehaviorY = 'none';
            }
            if (!window.__instafreeReelLockBound) {
              window.__instafreeReelLockBound = true;
              var touchStartY = 0;
              document.addEventListener('touchstart', function(e) {
                if (!window.__instafreeFiltersActive || !window.__instafreeConfig.blockReels) return;
                if (e.touches && e.touches.length > 0) touchStartY = e.touches[0].clientY;
              }, { passive: true, capture: true });

              document.addEventListener('touchmove', function(e) {
                if (!window.__instafreeFiltersActive || !window.__instafreeConfig.blockReels) return;
                if (!isSingleReelPath(window.location.pathname.toLowerCase())) return;
                var target = e.target;
                // Allow scrolling inside comments sheets or dialogs
                if (target && target.closest && target.closest('[role="dialog"]')) return;
                if (e.touches && e.touches.length > 0) {
                  var dy = Math.abs(e.touches[0].clientY - touchStartY);
                  if (dy > 14 && e.cancelable) {
                    e.preventDefault();
                    notifyNative('sharedReelScrollLocked', {});
                  }
                }
              }, { passive: false, capture: true });
            }
          }

          function scanDOM() {
            if (!window.__instafreeFiltersActive) return;
            var cfg = window.__instafreeConfig;
            var path = window.location.pathname.toLowerCase();

            // 1. Hide redundant bottom web navigation bar (only if pinned at bottom with nav links)
            if (cfg.hideNavAndPrompts) {
              var navCandidates = document.querySelectorAll('nav, div[role="tablist"]');
              navCandidates.forEach(function(el) {
                if (el.getAttribute('data-instafree-hidden')) return;
                var hasHome = !!el.querySelector('a[href="/"]');
                var hasExplore = !!el.querySelector('a[href="/explore/"], a[href="/explore"]');
                var hasInbox = !!el.querySelector('a[href="/direct/inbox/"], a[href^="/direct"]');
                if ((hasHome && hasExplore) || (hasHome && hasInbox)) {
                  var rect = el.getBoundingClientRect();
                  if (rect.height > 0 && rect.height <= 96 && rect.bottom >= window.innerHeight - 90) {
                    el.setAttribute('data-instafree-hidden', 'nav');
                  }
                }
              });

              // Hide "Open in app" / "Ouvrir dans l'application" banners
              var promptButtons = document.querySelectorAll('a, button, div[role="button"]');
              promptButtons.forEach(function(btn) {
                var txt = (btn.innerText || '').trim().toLowerCase();
                if (!txt || txt.length > 48) return;
                if (txt === 'open app' || txt === 'use the app' || txt === 'get the app' ||
                    txt === 'ouvrir l’app' || txt === "ouvrir l'app" || txt === "ouvrir dans l'application" ||
                    txt === "utiliser l'application") {
                  var banner = btn.closest('div[style*="fixed"], section, header > div');
                  if (banner && !banner.closest('article')) {
                    banner.setAttribute('data-instafree-hidden', 'prompt');
                  } else {
                    btn.setAttribute('data-instafree-hidden', 'prompt');
                  }
                }
              });
            }

            // 2. Experimental: Sponsored & Suggested posts on feed
            if (cfg.reduceSponsored && (path === '/' || path === '')) {
              var articles = document.querySelectorAll('article');
              articles.forEach(function(article) {
                if (article.getAttribute('data-instafree-hidden')) return;
                var text = (article.innerText || '').slice(0, 260).toLowerCase();
                if (text.indexOf('sponsored') !== -1 || text.indexOf('sponsorisé') !== -1) {
                  article.setAttribute('data-instafree-hidden', 'sponsored');
                  return;
                }
                if (text.indexOf('suggested for you') !== -1 ||
                    text.indexOf('suggestions pour vous') !== -1 ||
                    text.indexOf('suggested posts') !== -1 ||
                    text.indexOf('publications suggérées') !== -1) {
                  article.setAttribute('data-instafree-hidden', 'suggested');
                }
              });
            }

            // 3. Hide like/view counts without breaking buttons
            if (cfg.hideCounts) {
              var spans = document.querySelectorAll('article span, section span');
              spans.forEach(function(sp) {
                if (sp.children.length > 1 || sp.getAttribute('data-instafree-hidden')) return;
                var t = (sp.innerText || '').trim().toLowerCase();
                if (/^[0-9][0-9\\s.,km]*\\s*(likes?|j’aime|j'aime|views?|vues?)$/.test(t) ||
                    /^aimé par\\s/.test(t) || /^liked by\\s/.test(t)) {
                  sp.setAttribute('data-instafree-hidden', 'count');
                }
              });
            }

            // 4. Hide Stories tray on Home
            if (cfg.hideStories && (path === '/' || path === '')) {
              var storyRegions = document.querySelectorAll('[aria-label="Stories"], [aria-label="stories"]');
              storyRegions.forEach(function(r) { r.setAttribute('data-instafree-hidden', 'stories'); });
            }

            // 5. Disable autoplay on videos if requested
            if (cfg.disableAutoplay) {
              document.querySelectorAll('video').forEach(function(v) {
                v.autoplay = false;
                if (!v.dataset.instafreeUserPlay && !v.paused) {
                  v.pause();
                }
                if (!v.dataset.instafreePlayHooked) {
                  v.dataset.instafreePlayHooked = '1';
                  v.addEventListener('pointerdown', function() { v.dataset.instafreeUserPlay = '1'; }, { passive: true });
                }
              });
            }
          }

          applyCSS();
          guardReelsRoute();

          if (!window.__instafreeHooksInstalled) {
            window.__instafreeHooksInstalled = true;

            var origPush = history.pushState;
            history.pushState = function() {
              var res = origPush.apply(this, arguments);
              setTimeout(function() { guardReelsRoute(); scanDOM(); notifyNative('urlChanged', { url: window.location.href }); }, 50);
              return res;
            };

            var origReplace = history.replaceState;
            history.replaceState = function() {
              var res = origReplace.apply(this, arguments);
              setTimeout(function() { guardReelsRoute(); scanDOM(); notifyNative('urlChanged', { url: window.location.href }); }, 50);
              return res;
            };

            window.addEventListener('popstate', function() {
              setTimeout(function() { guardReelsRoute(); scanDOM(); notifyNative('urlChanged', { url: window.location.href }); }, 50);
            });

            var debounceTimer = null;
            var observer = new MutationObserver(function() {
              if (!window.__instafreeFiltersActive) return;
              if (debounceTimer) return;
              debounceTimer = setTimeout(function() {
                debounceTimer = null;
                scanDOM();
              }, 300);
            });
            observer.observe(document.documentElement || document.body, { childList: true, subtree: true });
          }

          if (document.readyState === 'loading') {
            document.addEventListener('DOMContentLoaded', scanDOM, { once: true });
          } else {
            scanDOM();
          }
        })();
        """
    }

    /// Safe DOM helpers triggered explicitly by native tab bar actions (no scraping/auth extraction).
    static let scrollToTopScript = """
    window.scrollTo({ top: 0, behavior: 'smooth' });
    """

    static let openProfileFromDOMScript = """
    (function() {
      var selectors = [
        'a[role="link"][href^="/"]:has(img[alt*="profile" i])',
        'nav a[href^="/"]:has(img)',
        'a[aria-label*="Profile" i]',
        'a[aria-label*="Profil" i]'
      ];
      for (var i = 0; i < selectors.length; i++) {
        try {
          var el = document.querySelector(selectors[i]);
          if (el) { el.click(); return true; }
        } catch (_) {}
      }
      var imgs = document.querySelectorAll('a img[alt]');
      for (var j = 0; j < imgs.length; j++) {
        var alt = (imgs[j].alt || '').toLowerCase();
        if (alt.indexOf('profile') !== -1 || alt.indexOf('profil') !== -1) {
          var link = imgs[j].closest('a');
          if (link) { link.click(); return true; }
        }
      }
      return false;
    })();
    """

    static let openCreateFromDOMScript = """
    (function() {
      var selectors = [
        'a[href="/create/select/"]',
        'a[href^="/create/"]',
        'svg[aria-label="New post"], svg[aria-label="Nouvelle publication"]',
        '[aria-label="New post"], [aria-label="Nouvelle publication"], [aria-label="Create"], [aria-label="Créer"]'
      ];
      for (var i = 0; i < selectors.length; i++) {
        var el = document.querySelector(selectors[i]);
        if (el) {
          var target = el.closest('a, button, div[role="button"]') || el;
          target.click();
          return true;
        }
      }
      return false;
    })();
    """

    static let focusSearchFromDOMScript = """
    (function() {
      var input = document.querySelector('input[aria-label*="Search" i], input[aria-label*="Recherch" i], input[placeholder*="Recherch" i], input[placeholder*="Search" i]');
      if (input) { input.focus(); input.click(); return true; }
      return false;
    })();
    """
}

/// Value-type snapshot of filter preferences for pure testing & script generation.
struct FilterSnapshot: Equatable {
    let hideWebNavigationAndAppPrompts: Bool
    let blockReelsAndLockSharedVideoScroll: Bool
    let reduceSponsoredAndSuggestions: Bool
    let hideLikeAndViewCounts: Bool
    let hideStoriesBar: Bool
    let disableVideoAutoplay: Bool
    let rawModeKillSwitch: Bool

    @MainActor
    init(preferences: AppPreferences) {
        self.hideWebNavigationAndAppPrompts = preferences.hideWebNavigationAndAppPrompts
        self.blockReelsAndLockSharedVideoScroll = preferences.blockReelsAndLockSharedVideoScroll
        self.reduceSponsoredAndSuggestions = preferences.reduceSponsoredAndSuggestions
        self.hideLikeAndViewCounts = preferences.hideLikeAndViewCounts
        self.hideStoriesBar = preferences.hideStoriesBar
        self.disableVideoAutoplay = preferences.disableVideoAutoplay
        self.rawModeKillSwitch = preferences.rawModeKillSwitch
    }

    init(
        hideWebNavigationAndAppPrompts: Bool = true,
        blockReelsAndLockSharedVideoScroll: Bool = true,
        reduceSponsoredAndSuggestions: Bool = true,
        hideLikeAndViewCounts: Bool = false,
        hideStoriesBar: Bool = false,
        disableVideoAutoplay: Bool = false,
        rawModeKillSwitch: Bool = false
    ) {
        self.hideWebNavigationAndAppPrompts = hideWebNavigationAndAppPrompts
        self.blockReelsAndLockSharedVideoScroll = blockReelsAndLockSharedVideoScroll
        self.reduceSponsoredAndSuggestions = reduceSponsoredAndSuggestions
        self.hideLikeAndViewCounts = hideLikeAndViewCounts
        self.hideStoriesBar = hideStoriesBar
        self.disableVideoAutoplay = disableVideoAutoplay
        self.rawModeKillSwitch = rawModeKillSwitch
    }
}
