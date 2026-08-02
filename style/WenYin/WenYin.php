<?php
/**
 * WenYin theme registration file for PunBB 1.4.6
 * Visual style inspired by wenyinos.com (purple gradient, soft cards)
 * Offline-only: no external CDN / online resources
 *
 * @license GPL v2
 */

if (!defined('FORUM'))
	exit;

// WenYin theme CSS (fully self-contained, no framework dependency)
$forum_loader->add_css($base_url.'/style/WenYin/WenYin.min.css?v=1.0', array('type' => 'url', 'weight' => 100, 'group' => FORUM_CSS_GROUP_DEFAULT));
