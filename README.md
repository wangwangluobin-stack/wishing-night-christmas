# 雪落成愿 · 心愿圣诞树 2.0

新版保存在 `v2/`。已配置独立 Supabase 免费项目，使用 PostgreSQL、RLS 和 Auth。

## 访客体验

- 开场动画、雪景、极光、粒子圣诞树；愿望化为星星、玻璃球、爱心、礼盒或雪花，可选五种颜色。
- 同一浏览器可以许多个愿望，每次成功提交独立生成一个挂饰。每分钟最多提交 12 次，避免误触和滥用。
- 在线模式下，访客共享最新最多 180 个匿名挂饰，移动端最多显示 100 个；累计心愿数量包含全部记录。访客只看到匿名挂饰，不会收到其他人的愿望文字。
- 访客数量基于浏览器生成的随机编号，不是实名身份或准确人数；清除浏览器数据或换设备会产生新编号。
- 管理后台：`v2/admin.html`，登录须通过 Supabase Auth 及管理员名单校验（支持邮箱登录链接）；可搜索、筛选、分页和导出 CSV。

## 免费 Supabase 接入步骤

1. 登录 https://supabase.com/dashboard，创建 Free 项目。
2. 在 SQL Editor 执行仓库 `database/supabase.sql` 全部内容，创建表、RPC、RLS 和最小权限策略。
3. 在 Authentication → Users 创建站点所有者账号，使用仅自己知道的强密码。复制该用户 UUID，在 SQL Editor 单独执行 `insert into public.wish_admins(user_id) values ('替换为该用户 UUID') on conflict do nothing;`。
4. 在项目 API 设置中找到 Project URL 和 publishable key（也可使用 legacy anon key）。修改 `v2/config.js`：

```js
window.WISH_CONFIG = {
  provider: 'supabase',
  url: 'https://YOUR_PROJECT_REF.supabase.co',
  anonKey: 'YOUR_PUBLIC_PUBLISHABLE_KEY'
};
```

只允许填写公开 publishable/anon key。**禁止提交 secret key、service_role key、数据库密码或管理员密码**。

5. 验证访客登录不必要、连续两次提交在另一浏览器可看到挂饰、普通访客无法读取正文，管理员登录后能够看到两条具体心愿。确认后将 `v2/` 的页面与 JS 一起部署到首页（或将首页重定向至 `v2/`）。
6. 若要删除测试数据，在私有 Supabase SQL Editor 仅删除指定测试记录。真实访客数据不要放入 GitHub。

生产配置使用 `provider: 'supabase'`；本机预览模式仍可通过修改 config.js 切换。管理员可输入绑定邮箱并发送登录链接；认证返回地址必须设置为实际的 `v2/admin.html`，普通访客无需登录。GitHub Pages 只负责托管静态页面，真实愿望存储由 Supabase 完成。

## 权限与维护

- 公共 RPC 只返回挂饰 ID、款式、颜色、创建时间和合计数；禁止游客直接 SELECT 私有表。
- 管理员名单由项目拥有者在私有 SQL Editor 中维护，不接受网页自注册为管理员。
- 免费资源配额与地区网络可达性由第三方服务决定；上线后建议在真实微信浏览器做一次完整测试。
