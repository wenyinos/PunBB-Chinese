<!DOCTYPE html>
<html <!-- forum_local -->>
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1.0" />
<!-- forum_head -->
</head>
<body>
	<!-- forum_messages -->
	<div id="brd-wrap" class="brd">
		<div <!-- forum_page -->>
			<header id="wy-topbar">
				<div class="wy-inner wy-topbar-inner">
					<div id="brd-head" class="gen-content">
						<!-- forum_skip -->
						<!-- forum_title -->
						<!-- forum_desc -->
					</div>
					<button type="button" id="wy-nav-toggle" class="wy-nav-toggle" aria-controls="brd-navlinks" aria-expanded="false" aria-label="切换导航菜单">
						<span></span><span></span><span></span>
					</button>
					<nav id="brd-navlinks" class="gen-content" aria-label="主导航">
						<!-- forum_navlinks -->
						<!-- forum_admod -->
					</nav>
				</div>
			</header>

			<div id="wy-subbar">
				<div class="wy-inner">
					<div id="brd-visit" class="gen-content">
						<!-- forum_welcome -->
						<!-- forum_visit -->
					</div>
				</div>
			</div>

			<div class="wy-inner wy-body">
				<!-- forum_announcement -->
				<div class="hr"><hr /></div>

				<main id="brd-main">
					<!-- forum_main_title -->
					<!-- forum_crumbs_top -->
					<!-- forum_main_menu -->
					<!-- forum_main_pagepost_top -->
					<!-- forum_main -->
					<!-- forum_main_pagepost_end -->
					<!-- forum_crumbs_end -->
				</main>

				<!-- forum_qpost -->
				<!-- forum_info -->
			</div>

			<div class="hr"><hr /></div>

			<footer id="wy-footer">
				<div class="wy-inner">
					<div id="brd-about">
						<!-- forum_about -->
					</div>
					<!-- forum_debug -->
				</div>
			</footer>
		</div>
	</div>
	<!-- forum_javascript -->
	<script>
	(function () {
		var toggle = document.getElementById('wy-nav-toggle');
		var nav = document.getElementById('brd-navlinks');
		if (toggle && nav) {
			toggle.addEventListener('click', function () {
				var open = nav.classList.toggle('is-open');
				toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
			});
			window.addEventListener('resize', function () {
				if (window.innerWidth >= 768 && nav.classList.contains('is-open')) {
					nav.classList.remove('is-open');
					toggle.setAttribute('aria-expanded', 'false');
				}
			});
		}
		var tables = document.querySelectorAll('#brd-main table');
		for (var i = 0; i < tables.length; i++) {
			var p = tables[i].parentNode;
			if (p && !p.classList.contains('wy-table-wrap')) {
				var w = document.createElement('div');
				w.className = 'wy-table-wrap';
				p.insertBefore(w, tables[i]);
				w.appendChild(tables[i]);
			}
		}
	}());
	</script>
</body>
</html>
