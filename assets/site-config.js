// 출시 전환: 구글 플레이 스토어 등록이 완료되면 아래 한 줄만 true로 바꾸세요.
const STORE_LIVE = false;
const PLAY_STORE_URL = "https://play.google.com/store/apps/details?id=kr.co.harual.app";

(function () {
  function applyStoreState() {
    var ctas = document.querySelectorAll("[data-store-cta]");
    ctas.forEach(function (el) {
      var href = el.getAttribute("data-store-href") || PLAY_STORE_URL;
      var variant = el.getAttribute("data-store-cta");
      if (STORE_LIVE) {
        el.setAttribute("href", href);
        el.setAttribute("target", "_blank");
        el.setAttribute("rel", "noopener noreferrer");
        el.removeAttribute("aria-disabled");
        el.setAttribute("data-store-state", "live");
        var mainLabel = el.querySelector("[data-store-main]");
        var subLabel = el.querySelector("[data-store-sub]");
        if (mainLabel) {
          mainLabel.textContent = "Google Play에서 받기";
        } else if (variant === "header") {
          el.textContent = "Google Play에서 받기";
        }
        if (subLabel) {
          subLabel.textContent = "Android 앱 다운로드";
        }
      } else {
        el.removeAttribute("href");
        el.setAttribute("role", "link");
        el.setAttribute("aria-disabled", "true");
        el.setAttribute("data-store-state", "soon");
        el.setAttribute("title", "Google Play 스토어 출시 준비 중입니다");
      }
    });

    var statusBadges = document.querySelectorAll("[data-launch-status]");
    statusBadges.forEach(function (badge) {
      if (STORE_LIVE) {
        badge.textContent = "Google Play 출시";
      }
    });
  }

  function initMobileNav() {
    var btn = document.querySelector("[data-nav-toggle]");
    var nav = document.getElementById("site-nav");
    if (!btn || !nav) return;

    btn.addEventListener("click", function () {
      var open = nav.classList.toggle("is-open");
      btn.setAttribute("aria-expanded", open ? "true" : "false");
    });

    document.addEventListener("keydown", function (e) {
      if (e.key === "Escape" && nav.classList.contains("is-open")) {
        nav.classList.remove("is-open");
        btn.setAttribute("aria-expanded", "false");
        btn.focus();
      }
    });
  }

  // 로컬 파일(file://)로 직접 열어 미리보기할 때도 폴더 링크가 index.html로 열리도록 보정
  function patchFileProtocolLinks() {
    if (window.location.protocol !== "file:") return;
    document.querySelectorAll("a[href]").forEach(function (a) {
      var raw = a.getAttribute("href");
      if (!raw || /^(https?:|mailto:|tel:|#)/i.test(raw)) return;
      if (raw.endsWith("/")) {
        a.setAttribute("href", raw + "index.html");
      }
    });
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", function () {
      applyStoreState();
      initMobileNav();
      patchFileProtocolLinks();
    });
  } else {
    applyStoreState();
    initMobileNav();
    patchFileProtocolLinks();
  }
})();
