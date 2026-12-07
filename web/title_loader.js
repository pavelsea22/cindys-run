// Browser loading screen: lays out the title art layers (scenery, Cindy and Baby Bear,
// the banner) for any window shape, the same way the in-game start screen does
// (game/ui/start_screen.gd; keep the numbers in sync). Godot's own loading image is one
// 16:9 picture, which a phone held upright crops to the middle. scripts/export_web.sh
// copies this file and the layers into the web build.
(function () {
	var GRASS_TOP = 662 / 823;
	var LANDSCAPE_BG_HEIGHT = 0.8, PORTRAIT_BG_HEIGHT = 0.62;
	var HEROES_HEIGHT = 0.42, PORTRAIT_HEROES_WIDTH = 0.85;
	var BANNER_WIDTH = 0.62, PORTRAIT_BANNER_WIDTH = 0.92;
	var TOP_MARGIN = 0.05, BANNER_GAP = 0.06;

	function place(img, x, y, w, h) {
		img.style.left = x + 'px';
		img.style.top = y + 'px';
		img.style.width = w + 'px';
		img.style.height = h + 'px';
	}

	function setUp() {
		var status = document.getElementById('status');
		if (!status) {
			return;
		}
		var layers = {};
		var loaded = 0;
		['background', 'heroes', 'banner'].forEach(function (name) {
			var img = document.createElement('img');
			img.className = 'title-layer';
			img.alt = '';
			img.onload = function () {
				loaded += 1;
				if (loaded === 3) {
					layout();
					status.classList.add('title-ready');  // swap from Godot's image
				}
			};
			img.src = 'title/' + name + '.png';
			status.insertBefore(img, status.firstChild);
			layers[name] = img;
		});
		// Inserted before each other: put them back in drawing order.
		status.insertBefore(layers.heroes, layers.background.nextSibling);
		status.insertBefore(layers.banner, layers.heroes.nextSibling);

		function layout() {
			if (loaded < 3) {
				return;
			}
			var w = status.clientWidth, h = status.clientHeight;
			var portrait = h > w;
			var bg = layers.background, he = layers.heroes, ba = layers.banner;
			var s = Math.max(w / bg.naturalWidth, h * (portrait ? PORTRAIT_BG_HEIGHT : LANDSCAPE_BG_HEIGHT) / bg.naturalHeight);
			var bgW = bg.naturalWidth * s, bgH = bg.naturalHeight * s;
			var bgTop = h - bgH;
			place(bg, (w - bgW) / 2, bgTop, bgW, bgH);

			var heroesAspect = he.naturalWidth / he.naturalHeight;
			var hh = portrait ? w * PORTRAIT_HEROES_WIDTH / heroesAspect : h * HEROES_HEIGHT;
			var heroesTop = bgTop + bgH * GRASS_TOP - hh * 0.96;
			place(he, (w - hh * heroesAspect) / 2, heroesTop, hh * heroesAspect, hh);

			var bannerAspect = ba.naturalWidth / ba.naturalHeight;
			var top = h * TOP_MARGIN;
			var bw = Math.min(w * (portrait ? PORTRAIT_BANNER_WIDTH : BANNER_WIDTH), (heroesTop - top) * bannerAspect);
			var bh = bw / bannerAspect;
			var gap = Math.min((heroesTop - top - bh) / 2, h * BANNER_GAP);
			place(ba, (w - bw) / 2, heroesTop - bh - gap, bw, bh);
		}
		window.addEventListener('resize', layout);
	}

	var css = document.createElement('style');
	css.textContent =
		'#status{overflow:hidden}' +
		'#status .title-layer{position:absolute;display:none;pointer-events:none}' +
		'#status.title-ready .title-layer{display:block}' +
		'#status.title-ready #status-splash{display:none!important}' +
		'#status-progress{z-index:2}';
	document.head.appendChild(css);
	if (document.readyState === 'loading') {
		document.addEventListener('DOMContentLoaded', setUp);
	} else {
		setUp();
	}
})();
