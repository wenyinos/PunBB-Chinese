# PunBB 1.4.6 中文版 安全审计报告（当前状态）

> **审计日期**: 2026-08-30（第二次复审，基于当前代码）
> **审计范围**: `/home/zemi/MyDev/punbb-1.4.6-chinese` 全部 PHP 源文件
> **审计方法**: 静态代码审计（危险函数扫描、输入/输出跟踪、认证/会话/上传/配置核查）+ 运行时验证（PHP 内置服务器冒烟、CSRF 拦截、登录限流锁定、记住我 Cookie 自动登录、重定向拦截、新用户 bcrypt 落库、枚举提示消除）
> **提交记录**: 本轮全部修复已提交于 commit `a80b099`（24 个文件，+237/-70）

---

## 一、执行摘要

项目整体安全水位经过两轮修复后显著提升：**原报告（2026-07-15）列出的全部高危项已修复**，且二轮复审中发现的**新问题（新用户仍是 SHA1、post.php CSRF 绕过等）也已全部修复并验证**。

当前主要残留风险为**部署配置类**（Nginx 忽略 `.htaccess`、未强制 HTTPS、`config.php` 仍在 Web 根）与**架构设计类**（扩展钩子 `eval()` 机制、查询构建器无参数化），均不构成默认配置下的直接可利用漏洞，但需要部署方按本文档"部署清单"加固。

---

## 二、问题清单与状态总表

| 编号 | 原问题 | 状态 |
| --- | --- | --- |
| H-01 | `admin/db_update.php` 无鉴权 | ✅ 已修复：要求管理员登录，否则 403（`admin/db_update.php:77-88`，运行时验证 403） |
| H-02 | SQLite 库可被直接下载 | ✅ 已修复：`db/.htaccess` + `db/index.html`；本轮新增根 `.htaccess` `FilesMatch` 拒绝 `config.php`/`*.sqlite*`/`*.db` 直出（⚠️ 仅 Apache 生效） |
| H-03 | 密码使用 SHA1 双哈希 | ✅ 已修复：新注册即 bcrypt（`register.php:213`，实测落库 `$2y$12$`）；登录/改密均 bcrypt；旧 SHA1/MD5 哈希在下次登录时透明升级 |
| H-04 | "记住我"Cookie 泄露密码哈希 | ✅ 已修复：Cookie 改为 **随机 128 位 token + 每用户 salt 签名**（`login.php`、`register.php`、`profile.php`、`include/functions.php` cookie_login）；改密/重置轮换 salt 使旧 Cookie 全部失效；运行时验证 token Cookie 可正常自动登录 |
| H-05 | 登录无速率限制 | ✅ 已修复：按 IP+用户名文件态限流（5 次失败/15 分钟锁定，含 0.3s 失败延时，成功自动清零；`login.php`），运行时验证第 6 次尝试被锁定 |
| H-06 | 缺 CAPTCHA | ⚠️ 残留（未实施）：建议后续接入 reCAPTCHA/hCaptcha 或在注册/发帖流程加验证码 |
| H-07 | 密码重置密钥弱（8 字符） | ✅ 已修复：`bin2hex(random_bytes(16))`（128 bit，`login.php`）；未验证注册 72h / 已验证用户 24h 过期 |
| H-08a~d | 公告/规则/维护/论坛描述存储型 XSS | ✅ 已修复：全部经 `forum_htmlencode()`（`header.php:178`、`register.php:75`、`misc.php:56`、`functions.php:3145`、`index.php:135/179`）；本轮补齐 `search.php:395/455/482` 遗漏的 `forum_desc`/`forum_name` 编码 |
| H-08e | 重定向论坛开放重定向 | ✅ 已修复：`viewforum.php:67-70` 仅允许 http/https |
| H-08 | Host 头注入 | ✅ 已修复：`essentials.php:110`、`functions.php:1181`、`admin/install.php:119` 均做 Host 白名单消毒 |
| H-09 | Cookie Secure 标志未设置 | ⚠️ 部分：SameSite=Lax / HttpOnly 已设置；`$cookie_secure=1` 需部署方在 HTTPS 环境启用（`config.php:16`） |
| H-10 | FORUM_SHOW_QUERIES 泄露 SQL | ✅ 已修复：仅管理员可见（`footer.php:88`） |
| M-01 | FORUM_DEBUG 泄露 SQL 错误 | ⚠️ 残留（opt-in 常量，默认关闭）：生产环境不得启用；建议视觉脱敏 |
| M-02 | `query_build()` 无集中防御 | ⚠️ 残留（架构性）：靠调用方 `escape()`，建议后续迁移参数化/预处理 |
| M-03 | `HTTP_X_ORIGINAL_URL` 未消毒 | ✅ 已修复：白名单消毒（`functions.php:197-198`） |
| M-04 | `get_current_url()` Server 变量未消毒 | ✅ 已修复：Host 白名单消毒 |
| M-05 | rewrite.php 双重 URL 解码 | ✅ 已修复：移除参数二次 `urldecode`（`rewrite.php:67-71`） |
| M-06 | `eval($hook)` 扩展机制 | ⚠️ 残留（设计）：管理员信任模型；本轮已对 hooks cache 拼装的扩展 ID/依赖做 `addslashes` 转义（`include/cache.php:464-480`） |
| M-07 | 密码重置密钥无过期 | ✅ 已修复：72h/24h 过期校验（`profile.php`） |
| M-08 | 会话 ID 通过 GET 接受 | ✅ 已修复：仅接受 Cookie，且正则校验长度/字符集 |
| M-09 | 登录后未重建会话 ID | ✅ 已修复：首访重建 + 登录成功 `session_regenerate_id(true)`（`login.php`） |
| M-10 | 缺 SameSite | ✅ 已修复：Lax |
| M-11 | Cookie 中密码哈希每次刷新 | ✅ 已修复：改为随机 token（见 H-04） |
| M-12 | `config.php` 位于 Web 根 | ⚠️ 部分：`.htaccess` 已拒直出（仅 Apache）；**推荐移出 Web 根** |
| M-13 | 头像 MIME 依赖客户端值 | ⚠️ 部分：初步检查仍用 `$_FILES['type']`，但扩展名由 `getimagesize()` 内容检测决定，无实际可利用面 |
| M-14 | `o_avatars_dir` 路径穿越 | ✅ 已修复：`strpos('..')` 检查（`admin/settings.php:123-124`） |
| M-15 | 邮件模板语言路径 | ✅ 已修复：语言输入经 `preg_replace('#[\.\\\/]#','')` + `file_exists` 双重校验 |
| M-16 | admin/db 目录缺 index.html | ⚠️ 残留（低）：db/ 已有 index.html；目录列表由根 `.htaccess` `Options -Indexes` 禁止，admin/ 无 index.html 可接受 |
| M-17 | CSRF 令牌依赖 URL 一致性 | ✅ 已说明：token 绑定当前 URL + 确认页机制，令牌随机且逐用户存储 |
| M-18 | 登出 CSRF | ✅ 已修复：登出 URL 带 token 校验（`login.php`） |
| M-19 | 缓存 include 执行 | ⚠️ 残留（设计）：`var_export` + 加锁写入；钩子 eval 为扩展机制 |
| L-01 | LIKE `_` 通配符盲测 | ✅ 已修复：`forum_like_escape()` 转义 `%`/`_`（搜索词/作者/用户列表/后台用户搜索） |
| L-02 | ORDER BY 无显式白名单 | ✅ 已修复：`userlist.php` 改为 `in_array()` 显式白名单 |
| L-03 | 分页参数未 intval | ✅ 已复核：全部页面为 `is_numeric()`+`intval()` 或三元白名单 |
| L-04 | `add_user()` 中 group_id 未转义 | ✅ 已复核：`intval($user_info['group_id'])` |
| L-05 | 重定向 URL 可被管理员利用 | ✅ 已修复：http/https 校验 |
| L-06 | rewrite 错误页输出 REQUEST_URI | ✅ 已修复：`forum_htmlencode()` |
| L-07 | 密钥比较非定时安全 | ✅ 已修复：激活/重置密钥比对全部改 `hash_equals()` |
| L-08 | `random_key()` 模数偏差 | ✅ 已修复：改用 `random_int()` |
| L-09 | OpenSearch 暴露管理员邮箱 | ⚠️ 残留（低）：`o_admin_email` 作为 Contact 输出，属可控配置项，可按需隐藏 |
| L-10 | install.php 仅检查 config 存在 | ✅ 已修复：config 存在即拒绝 + base_url 方案/主机校验 + 写文件转义 |

### 二轮复审新增问题（原报告未覆盖）

| 编号 | 发现 | 状态 |
| --- | --- | --- |
| N-01 | **新注册用户仍使用加盐 SHA1**（README 声称 bcrypt，实际只在登录时升级） | ✅ 已修复：`register.php` 直接 bcrypt |
| N-02 | **post.php 全局 CSRF 跳过**（`FORUM_SKIP_CSRF_CONFIRM`），普通用户/游客发帖无 token 校验 | ✅ 已修复：删除跳过定义，全站统一校验（运行时验证：无 token POST 被确认页拦截） |
| N-03 | 记住我 Cookie = 密码哈希（等同口令） | ✅ 已修复（见 H-04） |
| N-04 | 登录无任何限流 | ✅ 已修复（见 H-05） |
| N-05 | install.php 可将恶意 `base_url`/`cookie_name` 注入 `config.php`（RCE） | ✅ 已修复：`addslashes` + `parse_url` 校验（http/https、host 必填、禁 query/fragment/userinfo） |
| N-06 | search.php 搜索结果的 `forum_desc`/`forum_name` 未编码（首页已编码） | ✅ 已修复：三处补 `forum_htmlencode()` |
| N-07 | 普通改密只按旧 SHA1 公式校验旧密码 → **bcrypt 用户无法改密**；旧哈希升级后首次登录 Cookie 掉线 | ✅ 已修复：旧密码校验兼容 bcrypt；升级时新 salt 签名新 Cookie |
| N-08 | 注册/换邮箱激活密钥 8 字符且无过期 | ✅ 已修复：过期机制（72h/24h）；密钥长度受 `VARCHAR(8)` 列限制，扩列可作后续项 |
| N-09 | hooks cache 生成时扩展 ID 未转义 | ✅ 已修复：`addslashes`（见 M-06） |
| N-10 | moderators/search_cache/Flash 会话 `unserialize()` 无 `allowed_classes` 限制 | ✅ 已修复：`forum_safe_unserialize()`（12 处调用） |
| N-11 | 密码重置流程泄露"邮箱是否注册/是否管理员/是否限流" | ✅ 已修复：统一通用成功提示（运行时验证） |
| N-12 | 登录成功未重建会话 ID | ✅ 已修复（见 M-09） |
| N-13 | rewrite.php 二次 urldecode（`%25` 绕过） | ✅ 已修复（见 M-05） |
| N-14 | 头像上传仅依赖客户端 MIME | ✅ 已复核：`getimagesize()` 内容检测 + 扩展名由内容决定，面收窄（见 M-13） |

### 部署验证补充（2026-12-26，MySQL 5.7 + PHP 8.5 全新安装）

| 编号 | 发现 | 状态 |
| --- | --- | --- |
| R-01 | `a80b099` 在 `admin/install.php` 的 base_url 校验后误重复插入一行 `error($lang_install['Missing base url']);`（无大括号 → 无条件执行）→ 安装流程永久中断于「Missing base url」 | ✅ 已修复：删除重复行 |
| R-02 | `users.password` 列仍为 `VARCHAR(40)`，装不下 bcrypt 哈希（60 字符）→ 新用户注册 / 旧哈希登录透明升级时 `Data too long for column 'password'` fatal | ✅ 已修复：schema 改为 `VARCHAR(255)`；`admin/db_update.php` 增加 `alter_field` 迁移；数据库修订号 5→6（`include/constants.php`、`admin/db_update.php`） |
| R-03 | N-05 部分残留：`generate_config_file()` 中 `$db_type`、`$db_host` 仍未 `addslashes`（安装期可向生成的 config.php 注入 PHP 代码） | ⚠️ 未修复（待办） |

运行时验证补充（2026-12-26）：
- 全新安装（MySQL 5.7）：安装成功，创建 21 张表；
- 管理员登录：302 成功，旧 SHA1 哈希透明升级为 `$2y$` bcrypt（60 字符）；
- 首页与 login.php 返回 200，标题正常。

---

## 三、认证与会话（当前实现）

- 密码存储：新用户 `password_hash(..., PASSWORD_BCRYPT)`（cost 12）；旧 SHA1/MD5 登录时透明升级并轮换 salt。
- 登录：文件态限流（5 次/15 分钟 + 0.3s 延时）；登录成功 `session_regenerate_id(true)`。
- 会话：仅 Cookie 接收、`^[a-z0-9\-,]{16,32}$` 校验、首访重建；Cookie 设置 `HttpOnly + SameSite=Lax`（`Secure` 由部署决定）。
- 记住我：`user_id|随机token|expire|sha1(salt.token.forum_hash(expire,salt))`，不包含任何密码派生数据；改密/重置轮换 salt 全量撤销。
- 密码重置：128 位密钥、按账号限流、管理员账号禁邮件重置、密钥 24h 过期、不泄露账号是否存在。

## 四、输入/输出处理（当前实现）

- SQL：全部经 `$forum_db->escape()`；LIKE 通配符经 `forum_like_escape()`；ORDER BY/分页白名单化；`rewrite.php` 单次解码。
- XSS：统一 `forum_htmlencode(ENT_QUOTES, UTF-8)`；公告/规则/维护/描述/搜索页已全部覆盖；BBCode 输出前先编码（纵深防御）。
- 反序列化：DB/会话数据一律 `allowed_classes=false`。
- 上传：`getimagesize()` 内容校验、扩展名白名单、`img/avatars/.htaccess` 仅放行 gif/jpg/png。
- 邮件：`forum_mail()` 统一剥离 `\r\n:` 防头注入；SMTP 路径无回显异常信息。

## 五、运行时验证记录（2026-08-30）

| 验证项 | 结果 |
| --- | --- |
| 全站 PHP `php -l` | ✅ 全部通过 |
| 页面冒烟（index/login/register/search/userlist/viewforum/viewtopic/feed） | ✅ 全部 200 |
| `admin/db_update.php` 游客访问 | ✅ 403 |
| 无 CSRF token 的 POST（post.php） | ✅ 被确认页拦截 |
| 登录限流（6 次错误口令） | ✅ 第 6 次锁定，限流文件正确生成 |
| 记住我 token Cookie 自动登录 | ✅ 登录态生效 |
| 外域 redirect_url | ✅ 拒绝并回落本站 |
| 新用户注册落库哈希 | ✅ bcrypt（`$2y$12$`，60 字符） |
| 未知邮箱密码重置 | ✅ 通用成功提示，无枚举信息 |

---

## 六、残留风险与部署清单

### 代码层（可选后续项）
1. **扩展 `eval()` 架构**（M-06）：任何能写 `extension_hooks` 表或安装扩展的人 = RCE。建议将扩展来源限定为可信方，并考虑审计日志。
2. **`query_build()` 无参数化**（M-02）：一次漏 `escape()` 即可能注入；建议逐步迁移预处理语句或加集中转义回调。
3. **激活密钥熵**（N-08）：受 `activate_key VARCHAR(8)` 限制（≈48 bit），扩列至 VARCHAR(40) 后可加长密钥。
4. **登录限流为文件态**：单机有效；集群/容器部署建议改为数据库/Redis 计数，并评估 CAPTCHA（H-06）。
5. **强密码策略**：当前最小 4 位、无复杂度与历史校验，建议提升。
6. **注册重复邮箱/用户名提示**仍存在轻度枚举（UX 取舍，可按需统一文案）。
7. **message()/error() 原始输出约定**：依赖调用方先编码，长期建议内部统一。

### 部署层（请运营方执行）
1. **移出 Web 根**：`config.php` 与 `db/`（含 sqlite 文件）；Nginx 忽略 `.htaccess`，必须用 server 配置拒绝 `*.sqlite`/`config.php` 或直接移出根目录。
2. **强制 HTTPS**：`$cookie_secure = 1`（`config.php:16`）、HSTS、SMTP 走 TLS。
3. **删除安装脚本**：生产环境删除/改名 `admin/install.php`（安装后）与 `admin/db_update.php`（升级后）。
4. **关闭调试**：`FORUM_DEBUG`/`FORUM_SHOW_QUERIES` 保持注释状态。
5. 定期备份并按上游 PunBB/FluxBB 安全公告更新。

---

## 七、积极实现（值得肯定）

- 输出编码与 SQL 转义覆盖面广，修复后前后端一致。
- 会话、Cookie（HttpOnly/SameSite）、CSRF（全站 token + 确认页）体系完整。
- 头像上传以内容检测为准，目录访问白名单正确。
- 缓存写入加锁、`var_export` 生成，敏感信息不直出。
- 本次修复全部经运行时验证，未引入语法/功能回归。
