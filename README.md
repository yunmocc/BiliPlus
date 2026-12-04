# BiliPlus

Bilibili HD iPad 原版 IPA + dylib 增强项目。

## 目标

- 设置内新增 BiliPlus 入口，复用官方设置视觉风格或自绘分组列表
- 广告开关：开屏、热启动开屏、推荐流、详情页、播放器、暂停、搜索、番剧、直播、购物、我的页面
- 直播 UI：非核心入口逐个开关
- 我的页面：创作中心、投稿、创作首页、推荐服务等入口开关
- CDN：节点测速、优选、当前视频/音频 CDN 显示
- 空降助手：BilibiliSponsorBlock API、自动跳过、进度条标记

## 构建

GitHub Actions 在 macOS 上构建，产物为 `BiliPlus.dylib`。

## 注入

使用 TrollFools 注入原版 IPA，不预注入 IPA。

## 当前阶段

Phase 1：设置框架 + 广告开关 + 热启动开屏和推荐流广告修复。
