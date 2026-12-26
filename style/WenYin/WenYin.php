<?php
/**
 * WenYin theme registration file for PunBB-Chinese
 * Redesigned after Xiuno BBS 4.x: lightweight, classic blue-gray palette,
 * high information density, full-width post flow, and mobile-first responsiveness.
 * Offline-only: no external CDN / fonts / third-party frameworks.
 *
 * @license GPL v2
 */

if (!defined('FORUM'))
	exit;

// WenYin theme CSS (fully self-contained, zero framework dependency)
$forum_loader->add_css($base_url.'/style/WenYin/WenYin.min.css?v=2.4', array('type' => 'url', 'weight' => 100, 'group' => FORUM_CSS_GROUP_DEFAULT));
