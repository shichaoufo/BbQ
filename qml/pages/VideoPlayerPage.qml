import QtQuick 2.15
import QtQuick.Window 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import QtQuick.Effects

import FluentUI 1.0
import BiliQt 1.0
import "../components"

Rectangle {
    id: pageRoot
    color: FluTheme.backgroundColor
    radius: 8
    clip: true
    // 弹出页 Frame 框线：与 FluFrame 同款 1px 分割线边框，主题自适应
    border.width: 1
    border.color: FluTheme.dividerColor

    property string bvid: ""
    property string aid: ""
    property string cid: ""
    property string mid: ""
    property string videoTitle: "视频播放"
    property string upName: "加载中..."
    property string upFace: ""
    property string upPendantImage: ""
    property int upVerify: -1
    property string upFans: ""
    // UP 主投稿数（card 接口的 data.archive_count），与粉丝数拼成
    // "18.5万粉丝 · 1.2万视频"
    property int upArchiveCount: 0
    property int upVipType: 0
    property bool upHasCollect: false   // UP 主是否数字藏品(NFT)头像用户（钻石角标）

    // ===== 联合投稿 / 标签 =====
    // videoAuthors：联合投稿（staff）参与者，单人投稿时只放 owner 一个
    // 每项 { mid, name, face, title(身份：UP主/参演/…), vip, verify }
    property var videoAuthors: []
    property bool isJointVideo: false
    // videoTags：[{ id, name }]，来自 /x/tag/archive/tags
    property var videoTags: []
    property string viewCount: "0"
    property string danmakuCount: "0"
    property string pubDate: ""
    property string onlineCount: ""
    property string likeCount: "0"
    property string coinCount: "0"
    property string favoriteCount: "0"
    property int rawLikeCount: 0
    property int rawCoinCount: 0
    property int rawFavoriteCount: 0
    property string shareCount: "0"
    property string cover: ""
    property string description: ""
    // 作者声明（"含AI生成内容"等），来自 view 接口的 argue_info.argue_msg。
    // 空串 = 没有声明；UP 主主动勾选，不是平台自动判定。
    property string argueMsg: ""
    // 是否显示"未经作者授权 禁止转载"（view 接口 rights.no_reprint）
    property bool noReprint: false
    property bool isLiked: false
    property bool isDisliked: false
    property bool isCoined: false
    property int coinCountToday: 0
    property int lastCoinMultiply: 0
    property int lastCoinSelectLike: 0
    property bool lastDislikeOldLiked: false
    property bool lastDislikeOldDisliked: false
    property bool isFavorited: false
    property bool isFollowing: false
    property bool isPlaying: false
    property string replyToUser: ""
    property string replyRpid: ""
    property string replyRootRpid: ""

    // 退出「回复某人」状态。三个字段必须一起清 —— 只清 replyToUser 会让
    // replyRpid / replyRootRpid 残留，之后直接发普通评论会被服务端当成楼中楼
    // 回复挂到旧楼层下面。取消与发布都走这里（与 CommentPanel 同名同义）。
    function cancelReply() {
        pageRoot.replyToUser = ""
        pageRoot.replyRpid = ""
        pageRoot.replyRootRpid = ""
    }
    property bool commentSortByHeat: true
    property int commentTotal: 0
    // 首屏评论是否在请求中（commentLoadingMore 只管"加载更多"）。
    // 用来区分"还没拿到数据"与"这个视频就是没评论"。
    property bool commentLoading: false
    property int commentPage: 0
    property bool commentLoadingMore: false
    property bool commentHasNextPage: true
    property var videoUrlInfo: null
    property int videoDuration: 0
    property string defaultFavoriteFid: ""
    property bool pendingFavoriteClick: false
    property bool historyReported: false
    property int loadRetryCount: 0
    property string loadErrorMsg: ""
    property bool loadFailed: false
    property bool wasClosed: false
    property string loadingBvid: ""
    property int playbackRetryCount: 0
    // ===== CDN 健康/逃生（见 PlayUrlManager.reportCdnResult 的注释）=====
    // 当前这次流用的是哪个 host（首帧看门狗上报成功/失败时用）
    property string _cdnHostInUse: ""
    // 本次流是否已经出过首帧（fileLoaded）。false 且 3 秒仍未出 → 判该线路不通
    property bool _firstFrameSeen: false
    // 本次加载累计"因首帧超时换源"的次数；到 3 就认为是签名/风控问题而不是节点
    property int _cdnFailoverCount: 0
    // 换过一轮签名（重新请求 playurl）没有；每个视频只换一次，避免死循环
    property bool _cdnSignatureRefreshed: false
    // ===== CDN 吞吐打分（P1a）=====
    // 本次视频轨码率（bps，来自 dash.video[].bandwidth）。为 0 时（如纯 FLV）
    // 无法判断"够不够快"，直接不打分
    property int _videoBandwidth: 0
    // 连续不达标的采样次数（每 2 秒一次），满 3 次才记一次"跑不动"
    property int _cdnSlowSamples: 0
    // 记录没有达标过、但也没到"记一次"的中间态，用于日志
    property int _cdnLastSampleBps: 0
    // 音轨丢失单独计数：它在"重开成功"后不会像 playbackRetryCount 那样在
    // fileLoaded 里清零，否则流本身一直坏会变成每 2 秒无限重开。
    property int _audioLossRetries: 0
    property int _savedPositionBeforeRetry: 0
    property bool _retryingPlayback: false
    // 画面卡死看门狗状态（见文件后部 videoStallWatchdog 的长注释）
    property int _stallTicks: 0
    property int _stallRecoverCount: 0
    property int _stallLastFrames: -1
    property int _stallLastPos: -1
    // 音频停滞看门狗状态（与画面看门狗对称，见 audioStallWatchdog）
    property int _audioStallTicks: 0
    property int _audioStallLastPos: -1
    property real _audioStallLastPts: -1
    // 进度条拖动防抖：拖动中累积的目标位置，停手 180ms 才真正 seek
    // （拖动每像素一次 seek 会堵死两条 HTTP 流的 demuxer，见 progressSlider 注释）
    property int _seekPendingMs: 0
    // 进度条显示值锁定：-1 表示跟随 mpvPlayer.position。
    // 点击/拖动进度条后设为目标位置并锁定一段时间 —— 因为 seek 是异步的
    // （180ms 防抖 + mpv 处理），期间 position 还是旧值，若 value 直接绑
    // position，滑块会被拽回原位再跳过去，表现为"在点击处和原位之间来回闪"。
    property int _seekDisplayMs: -1
    // seek 卡死看门狗的状态：最后一次 seek 的发起时间与目标位置。
    // 见 seekStallWatchdog
    property double _seekRequestedAt: 0
    property int _seekTargetMs: 0
    // 播放停滞看门狗状态（正常播放也会卡，见 playbackStallWatchdog）
    property int _playbackStallTicks: 0
    property int _lastPlaybackPos: -1
    property int _playbackStallRecoverCount: 0

    // 从播放地址里取 host（CDN 健康表上报用）
    function urlHostOf(u) {
        var m = /^[a-zA-Z][a-zA-Z0-9+.\-]*:\/\/([^\/?#]+)/.exec(u || "")
        return m ? m[1].toLowerCase() : ""
    }

    // ===== CDN 健康表接口的安全包装 =====
    // 为什么要包一层：这些是 C++ 的 Q_INVOKABLE，若某天没能从 QML 访问到
    // （比如声明被放进类的 private 段 —— Qt 6 的 moc 会把访问级别写进元对象，
    // 私有段的方法 QML 调不到，运行时报 "Property 'x' is not a function"），
    // 直接调用会抛异常并**中断整个信号处理函数**。
    // onFileLoaded 里那一句曾经就是这样：异常一抛，后面的历史进度恢复
    // （pendingSeekTimer.restart）和弹幕请求全部被跳过 —— 表现为"打开看过的
    // 视频不再自动续播"。所以这里统一用 typeof 判空，宁可不记健康表，
    // 也不能让播放流程断掉。
    function cdnReportResult(url, ok, bytes) {
        if (typeof PlayUrlManager.reportCdnResult === "function")
            PlayUrlManager.reportCdnResult(url, ok, bytes)
    }
    function cdnIsHostBlocked(url) {
        return typeof PlayUrlManager.cdnHostBlocked === "function"
                ? PlayUrlManager.cdnHostBlocked(url) : false
    }
    function cdnReportThroughput(url, bps, required) {
        if (typeof PlayUrlManager.reportCdnThroughput === "function")
            PlayUrlManager.reportCdnThroughput(url, bps, required)
    }

    // 从候选列表里挑一个"当前未处于退避期"的地址：从 startIdx 起找一圈，
    // 全都在退避就退回 startIdx 那个（宁可试一次，也别没得播）
    function pickCdnCandidate(list, startIdx) {
        if (!list || list.length === 0) return ""
        var n = list.length
        for (var i = 0; i < n; ++i) {
            var idx = (startIdx + i) % n
            if (!cdnIsHostBlocked(list[idx])) return list[idx]
        }
        return list[startIdx % n]
    }

    // 所有 seek 的统一入口（进度条 / 键盘 / 时间戳跳转 / 章节…）。
    // 除了转发给 mpv，还记录"发起的时刻 + 目标位置"，供 seekStallWatchdog
    // 判断这次 seek 是否被卡住。
    function doSeek(ms) {
        // 往回拖到中段：之前判定的"已播完"作废，否则进度条会一直被钉在结尾
        // （displayPositionMs 的钳制）看着骗人
        if (mpvPlayer.duration > 0 && ms < mpvPlayer.duration - 1500) {
            if (pageRoot._steinSegmentEnded) {
                pageRoot._steinSegmentEnded = false
                pageRoot._steinLastPos = -1
                pageRoot._steinStallTicks = 0
            }
            if (pageRoot._mediaEnded) {
                pageRoot._mediaEnded = false
                pageRoot._mediaLastPos = -1
                pageRoot._mediaStallTicks = 0
            }
        }
        pageRoot._seekTargetMs = ms
        pageRoot._seekRequestedAt = Date.now()
        mpvPlayer.seek(ms)
    }
    // 上次音频丢失的时间戳（ms）：用于重试计数的"事件窗口"重置——
    // 同一个视频长时间播放时网络会抖很多次，不让历史上限把后续独立事件卡死
    property double _lastAudioLossAt: 0
    
    // 番剧相关属性
    property bool isBangumi: false
    property string seasonId: ""
    property string epId: ""
    property int seasonType: 0
    property string bangumiTitle: ""
    property string bangumiCover: ""
    property int bangumiTotalCount: 0
    property string bangumiIndexFormat: ""
    property bool _bangumiFetchingVideoInfo: false  // 标记是否正在为番剧获取视频详情
    property bool _bangumiEpisodesLoaded: false

    // ====== 番剧播放 PGC fallback / 防死循环（显式声明，否则 QML 动态赋值会抛 "Cannot assign to non-existent property"）======
    //  典型场景：仙王的日常生活 第二季，普通 /x/player/wbi/playurl 返回 "啥都没有"（空 playurl），
    //  必须使用 PGC 专用 /pgc/player/web/playurl（PlayUrlManager.getSeasonPlayUrl）。
    property string __bangumiLoopKey: ""        // 格式："{epId}|{cid}"，用于识别同一 ep 的回退循环
    property int __bangumiPlayLoopCount: 0      // 同 (epId,cid) 上 normal→PGC 的回退次数，≥2 就直接硬调 PGC 接口
    property bool __forcePgcPlayUrl: false      // =true 时，real-bvid 分支直接调 PGC getSeasonPlayUrl，不再尝试普通 getPlayUrl

    // ===== 兜底右键（必须声明在最前面）=====
    // QML 同层"后声明者在上"。这条若留在文件末尾，就会盖住整个内容区，导致评论
    // 卡片上的右键菜单永远收不到事件（这也正是"右键任何地方都关页面"的原因）。
    // 放在最前它才是真正的"兜底"：内容区里没人处理的右键才轮到它。
    //（内容区里会接右键的只有评论卡片的 TapHandler；图片预览层与迷你窗都声明在
    //  本条之后，仍在它之上，优先级不变。）
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: (mouse) => {
            // 评论右键菜单开着时：右键只收菜单，不关页面（右键菜单的通行约定）。
            // 这里显式判断，不依赖"弹窗会不会吃掉外部按下"这种不确定行为。
            if (commentMenu.opened) {
                commentMenu.close()
                mouse.accepted = true
                return
            }
            // 全屏状态下：右键先退出全屏（符合常见播放器交互预期），再右键才关闭页面
            if (pageRoot.isFullScreen) {
                pageRoot.isFullScreen = false
                mouse.accepted = true
                return
            }
            closePopups()
            App.closeVideo()
        }
    }

    FluInfoBar {
        id: pageInfoBar
        root: pageRoot
    }

    // 拦截滚轮事件，防止穿透到底层主页滚动。
    // z 设为 0 并启用 hover，确保它能正常接收未被内部 Flickable 消费的滚轮事件。
    MouseArea {
        anchors.fill: parent
        z: 0
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        onWheel: (wheel) => wheel.accepted = true
    }

    // ============ 评论右键菜单（复制）============
    // 为什么不直接做"可拖拽选中"：评论列表用左键拖拽滚动（触摸手势的桌面模拟）。
    // 而 Qt 里 TextEdit 一旦 selectByMouse 为真就会 setKeepMouseGrab(true)
    // （见 qquicktextedit.cpp）—— 这正是父 Flickable 判断"能否抢走拖拽"时要看的
    // 标志位，于是"鼠标选中"与"拖拽滚动"在 Qt 层面共用同一个开关，拆不开。
    // 右键菜单只接受右键，完全不碰左键事件链，正文也不必从 Text 换成 TextEdit。
    property string contextRawText: ""
    property string contextPermalink: ""

    function closeCommentMenu() { commentMenu.close() }

    // QML 没有直接的剪贴板 API。隐藏 TextEdit 走 selectAll()+copy() 是标准做法：
    // copy() 把 QTextDocument 的选中内容写入系统剪贴板，与控件是否可见无关。
    function copyToClipboard(text) {
        var s = String(text || "")
        if (s === "") return
        clipboardHelper.text = s
        clipboardHelper.selectAll()
        clipboardHelper.copy()
    }

    // 评论永久链接：B 站 web 的锚点约定是 {页面地址}#reply{rpid}，楼中楼也能定位。
    function commentPermalinkOf(rpid) {
        if (pageRoot.bvid === "" || rpid === undefined || rpid === null) return ""
        var id = String(rpid)
        if (id === "" || id === "0") return ""
        return "https://www.bilibili.com/video/" + pageRoot.bvid + "#reply" + id
    }

    // 右键的一次「命中」= 一条评论的原文 + 它的永久链接。挂在卡片/楼中楼行上，
    // 由 commentMetaAt() 在右键时取用（见那边的注释）。
    function commentMetaOf(rawText, rpid) {
        return { text: String(rawText || ""), permalink: commentPermalinkOf(rpid) }
    }

    // 从落点解析出「这次右键点的是哪条评论」。
    //
    // 为什么需要它：卡片上的右键 Handler 只有一个（整张卡片一个），但卡片里嵌着
    // 已展开的楼中楼 —— 落点到底属于主评论还是某条子评论，得自己算。
    // 做法是两步：
    //   ① 从卡片往下逐层 childAt，钻到落点处最深的那个可见 Item ——
    //      QQuickItem::childAt() 只看 visible 且 opacity≠0 的子项，所以楼中楼没
    //      展开时天然钻不进它的分支；
    //   ② 再沿 parent 往上找第一个带 commentMeta 标记的祖先。**近者优先**，
    //      于是楼中楼行永远赢过它所属的卡片。
    // 这个判定与声明顺序、与 Qt 的 handler 投递/抓取顺序都无关，是确定性的。
    //
    // 为什么不"主评论挂一个 Handler、楼中楼再挂一个"：两个 Handler 上下重叠时，
    // 这次 tap 给谁由 Qt 的投递与抓取顺序决定（实测外层卡片赢），语义不稳定。
    function commentMetaAt(root, sceneX, sceneY) {
        var it = root
        var guard = 0
        while (it && guard < 64) {
            var local = it.mapFromItem(null, sceneX, sceneY)
            var child = it.childAt(local.x, local.y)
            if (!child) break
            it = child
            guard++
        }
        while (it) {
            var meta = it.commentMeta
            if (meta !== undefined && meta !== null) return meta
            it = it.parent
        }
        return null
    }

    // eventPoint 优先（右键落点）；取不到时退化为被点卡片的左上角，
    // 避免菜单飘到窗口角落。
    function openCommentContextMenu(rawText, permalink, eventPoint, anchorItem) {
        contextRawText = String(rawText || "")
        contextPermalink = String(permalink || "")
        var scene = (eventPoint && eventPoint.scenePosition)
                  ? eventPoint.scenePosition
                  : (anchorItem ? anchorItem.mapToItem(null, 0, 0) : null)
        if (!scene) return
        var p = commentMenu.parent.mapFromItem(null, scene.x, scene.y)
        commentMenu.x = p.x
        commentMenu.y = p.y
        commentMenu.open()
    }

    // 剪贴板助手（不可见，不参与布局）
    TextEdit {
        id: clipboardHelper
        visible: false
    }

    // FluMenu 继承自 QtQuick.Controls.Menu，具备 x/y/open()/close()/opened
    FluMenu {
        id: commentMenu

        // 「菜单开着时右键别处 = 先收菜单、不关页面」正是靠这里的 modal 拿到的。
        // Qt 6 qquickpopup.cpp 的 handlePress() 按顺序做两件事：
        //   ① tryClose(point, CloseOnPressOutside) —— 按下那一刻菜单就关了；
        //   ② return blockInput(item, point) —— 决定这次按下要不要拦下来。
        // 而 blockInput() 对**非模态**弹窗一律返回 false（源码注释原话：don't block
        // presses and releases ... outside a non-modal popup）。于是同一次右键的按下
        // 继续传给下面那条页面级"右键关页面"的 MouseArea，等到 release 触发它的
        // onClicked 时 opened 已经是 false —— 它判断不出来，就把播放页关了。
        // 设成 modal 后 blockInput() 返回 true，Overlay 的 eventFilter 直接吞掉这次
        // 按下（源码注释也写明了 non-dimming modal popups block the event），页面兜底
        // 根本收不到，只有菜单自己收起来。
        modal: true
        // dim 必须显式关掉：modal 会连带把 dim 置为 true，而 FluMenu 给模态弹窗画的
        // 遮罩是半透明全窗矩形（它自己的 T.Overlay.modal），右键菜单不该把整个窗口压暗。
        // modal + dim=false 时 Qt 不创建 dimmer，blockInput() 里 `!dimmer` 分支成立，
        // 拦截照旧生效 —— 这正是源码里说的 "non-dimming modal popup"。
        dim: false

        FluMenuItem {
            text: "复制评论内容"
            enabled: pageRoot.contextRawText !== ""
            onTriggered: pageRoot.copyToClipboard(pageRoot.contextRawText)
        }
        FluMenuItem {
            text: "复制评论链接"
            visible: pageRoot.contextPermalink !== ""
            onTriggered: pageRoot.copyToClipboard(pageRoot.contextPermalink)
        }
    }

    property ListModel commentModel: ListModel {}
    property ListModel recommendModel: ListModel {}
    property ListModel uploadModel: ListModel {}
    
    // 延迟加载相关属性
    property bool _commentsLoaded: false
    property bool _relatedLoaded: false
    property bool _relatedRetryBangumi: false
    property bool _uploadsLoaded: false
    property bool _pendingLoadComments: false
    property string _loadingBvid: ""
    property string _loadingMid: ""
    property bool _needLoad: false
    property ListModel episodesModel: ListModel {}  // 选集列表（ugc_season）
    property ListModel pagesModel: ListModel {}  // 分P列表（pages）
    property int uploadPage: 1
    property int uploadTotalPages: 0
    property bool hasUgcSeason: false  // 是否有合集
    property int seasonCurrentIndex: -1  // 当前视频在合集中的索引
    property string seasonTitle: ""  // 合集标题
    property bool hasPages: false  // 是否有多个分P
    property int pageCurrentIndex: -1  // 当前分P索引
    // 分段章节（view_points）：[{title, from, to}]，from/to 单位秒；无章节为空数组
    property var viewPoints: []
    // 可用字幕轨：[{lang, title, url, isAi}]，来自 playurl 响应的 data.language。
    // 空数组表示该视频没有字幕，设置抽屉里的"字幕"下拉随之置灰。
    // B站字幕是外挂文件（subtitle_lang），由 mpv 的 sub-add 加载、libmpv 渲染
    property var subtitleTracks: []
    // 当前选中的字幕轨索引；-1 = 关闭字幕
    property int currentSubtitleIndex: -1
    // 空降助手标注片段：[{start, end, category, uuid}]，start/end 单位秒。
    // bsb.conf 缺失时 SponsorBlockManager.available=false，此数组恒为空
    property var sponsorSegments: []
    property bool sponsorEnabled: true           // 自动跳过开关（持久化）
    // 空降助手：菜单里取消勾选的类别（key 数组）。空数组 = 全部类别都自动跳过。
    // 存成逗号分隔串，跟随播放设置持久化
    property var sponsorSkipDisabled: []
    property bool miniProgressEnabled: true      // 控制栏隐藏时常驻 mini 进度条（持久化）
    property string _sponsorFetchedKey: ""       // 已查询过的 bvid:cid（去重）
    property real _sponsorSkipGuardMs: 0         // 跳过防重入护栏（该时刻前不再触发）
    property string _pendingPageCid: ""  // 切换分P时保存的目标CID
    property int _pendingPageIndex: -1  // 切换分P时保存的目标索引
    
    // 选集 / 合集列表自动滚动标记：首次切换到对应 tab 时为 false，滚过后置 true；
    // clearData / loadData 切换视频时重新置为 false，让下一集 / 下一个番剧重新滚到当前集
    property bool _pagesListAutoScrolled: false
    property bool _ugcEpisodesAutoScrolled: false
    
    // 动态标签列表
    property var pivotTabs: {
        var tabs = ["评论 " + commentTotal]
        if (pagesModel.count > 1) tabs.push("选集")
        if (hasUgcSeason) tabs.push("合集")
        tabs.push("推荐")
        if (!isBangumi) tabs.push("投稿")
        return tabs
    }
    property int tabCount: pivotTabs.length
    
    // StackLayout 结构（固定索引）:
    // index 0: 评论
    // index 1: 选集 (Loader, active: pagesModel.count > 1)
    // index 2: 合集 (Loader, active: hasUgcSeason)
    // index 3: 推荐
    // index 4: 投稿
    // 打开 UP 主用户主页（头像/用户名点击）。经 App 广播由当前可见导航页
    // 处理：关闭本视频播放页 + 打开主页
    function openUpProfile() {
        if (String(pageRoot.mid) === "") return
        App.openUserProfile(String(pageRoot.mid), pageRoot.upName, pageRoot.upFace, pageRoot.upVerify)
    }

    // 联合投稿里点某位参与者：用该参与者自己的 mid/头像打开主页
    function openUpProfileById(mid) {
        if (mid === undefined || mid === null || String(mid) === "" || String(mid) === "0") return
        for (var i = 0; i < pageRoot.videoAuthors.length; i++) {
            var a = pageRoot.videoAuthors[i]
            if (String(a.mid) === String(mid)) {
                App.openUserProfile(String(mid), a.name || "", a.face || "", a.verify === undefined ? -1 : a.verify)
                return
            }
        }
        App.openUserProfile(String(mid), "", "", -1)
    }

    // 打开评论区用户主页（本页评论列表为自绘 delegate，非 CommentPanel 组件）
    function openCommentUserPage(mid, name, face) {
        if (mid === undefined || mid === null || String(mid) === "") return
        App.openUserProfile(String(mid), String(name || ""), String(face || ""))
    }

    function stackIndexOf(tabName) {
        switch(tabName) {
        case "评论": return 0
        case "选集": return 1
        case "合集": return 2
        case "推荐": return 3
        case "投稿": return 4
        default: return 0
        }
    }
    
    function switchTab(tabIndex) {
        // 切页时把"回顶"动画停掉：它可能正跑在上一个（马上不可见的）页面上
        topScrollAnim.stop()
        var tabName = pivotTabs[tabIndex]
        var targetIndex = stackIndexOf(tabName)
        rightStack.currentIndex = targetIndex

        // ===== 首次切换到「选集 / 合集」tab 时，自动把当前播放集滚动到可视区中心（避开默认 top 遮挡）=====
        // 仅第一次滚动，之后用户切换 tab 不再强制滚（用户可能自己拖了滚动条想保留位置）；
        // 每次 clearData / 打开新番剧时会重新置为 false，让下次打开新番剧再滚。
        if (targetIndex === stackIndexOf("选集") && !pageRoot._pagesListAutoScrolled) {
            pagesAutoScrollTimer.restart()
        } else if (targetIndex === stackIndexOf("合集") && !pageRoot._ugcEpisodesAutoScrolled) {
            ugcEpisodesAutoScrollTimer.retryCount = 0
            ugcEpisodesAutoScrollTimer.restart()
        }
    }

    // 再次点击"当前已选中"的标签 → 该页回到顶端（Pivot 的常见交互：
    // 点到已选中的 tab 不再重复切页，而是把内容滚回顶部）。
    // 返回 false 表示这一页没有可滚动的容器（比如 Loader 还没就绪），调用方忽略即可。
    function scrollTabToTop(tabIndex) {
        var stackIdx = stackIndexOf(pivotTabs[tabIndex])
        var flick = null
        switch (stackIdx) {
        case 0: // 评论
            flick = commentFlickable
            break
        case 1: // 分P / 番剧选集（在 Loader 里，id 只在 Component 内部可见）
            flick = pagesTabLoader && pagesTabLoader.active ? pagesTabLoader.item : null
            break
        case 2: // 合集
            flick = ugcEpisodesTabLoader && ugcEpisodesTabLoader.active ? ugcEpisodesTabLoader.item : null
            break
        case 3: // 推荐
            flick = recommendFlick
            break
        case 4: // 投稿
            flick = upVideoFlick
            break
        }
        if (!flick) return false
        if (flick.contentY <= 0) return true      // 已经在顶端，不用动
        flick.cancelFlick()                       // 有惯性滚动时先停住，否则会被它抢
        topScrollAnim.stop()
        topScrollAnim.target = flick
        topScrollAnim.from = flick.contentY
        topScrollAnim.to = 0
        topScrollAnim.start()
        return true
    }

    // 回顶用显式动画：不能给 contentY 加 Behavior（那会影响用户自己拖动/惯性）
    NumberAnimation {
        id: topScrollAnim
        property: "contentY"
        duration: 220
        easing.type: Easing.OutCubic
    }

    // 两个「选集自动滚」Timer：延迟 1 帧（interval=0 或 16ms 等效下一个事件循环 tick）
    // 原因：rightStack.currentIndex 刚赋值的瞬间，Loader 里面的 Flickable/delegate 可能还在 layout，
    //       height/contentHeight/y 可能没算出来，直接设 contentY 会被下一帧 layout 覆盖；
    //       下一个 tick 再赋值，所有尺寸已经稳定，计算一定准确。
    Timer {
        id: pagesAutoScrollTimer
        interval: 0
        repeat: false
        onTriggered: scrollPagesToCurrentIndex()
    }
    Timer {
        id: ugcEpisodesAutoScrollTimer
        interval: 50
        repeat: false
        property int retryCount: 0
        onTriggered: scrollUgcEpisodesToCurrentIndex()
    }

    // 【分P/番剧选集（Stack index=1）】滚到 pageCurrentIndex 对应条目中心
    function scrollPagesToCurrentIndex() {
        var idx = pageRoot.pageCurrentIndex
        var count = pageRoot.pagesModel.count
        if (idx < 0 || idx >= count) {
            pageRoot._pagesListAutoScrolled = true  // 避免之后每次切 tab 都打日志
            return
        }
        // 通过 Loader.item 拿到 Flickable（pagesFlickable 的 id 只在 Loader.sourceComponent 内部可见）
        var loader = pagesTabLoader
        if (!loader || !loader.active) {
            pagesAutoScrollTimer.restart()
            return
        }
        var flick = loader.item  // pagesFlickable（id 只在 Component 内部可见，外部需通过 item 访问）
        if (!flick) {
            pagesAutoScrollTimer.restart()
            return
        }
        var col = flick.contentItem ? flick.contentItem.children[0] : null
        if (!col) {
            pagesAutoScrollTimer.restart()
            return
        }
        // 每个 delegate 高度 44，间距 Theme.spacingSmall；用 col.childAt 兜底拿真实 y 更准
        var delegateItem = col.children[idx]
        if (!delegateItem) {
            pagesAutoScrollTimer.restart()
            return
        }
        var itemTopInContent = col.y + delegateItem.y
        var itemCenterInContent = itemTopInContent + delegateItem.height / 2
        var viewportCenter = flick.height / 2
        var targetY = itemCenterInContent - viewportCenter
        // clamp 到合法范围：contentY 不能 < 0，也不能 > contentHeight - height
        var maxY = Math.max(0, flick.contentHeight - flick.height)
        targetY = Math.max(0, Math.min(targetY, maxY))
        flick.contentY = targetY
        pageRoot._pagesListAutoScrolled = true
    }

    // 【UGC 合集选集（Stack index=2）】滚到 seasonCurrentIndex 对应条目中心（逻辑同分P）
    function scrollUgcEpisodesToCurrentIndex() {
        var idx = pageRoot.seasonCurrentIndex
        var count = pageRoot.episodesModel.count
        if (idx < 0 || idx >= count) {
            pageRoot._ugcEpisodesAutoScrolled = true
            ugcEpisodesAutoScrollTimer.retryCount = 0
            return
        }
        var loader = ugcEpisodesTabLoader
        if (!loader || !loader.active) {
            if (ugcEpisodesAutoScrollTimer.retryCount < 10) {
                ugcEpisodesAutoScrollTimer.retryCount++
                ugcEpisodesAutoScrollTimer.restart()
            } else {
                pageRoot._ugcEpisodesAutoScrolled = true
                ugcEpisodesAutoScrollTimer.retryCount = 0
            }
            return
        }
        var flick = loader.item
        if (!flick || flick.height <= 0 || flick.contentHeight <= 0) {
            if (ugcEpisodesAutoScrollTimer.retryCount < 10) {
                ugcEpisodesAutoScrollTimer.retryCount++
                ugcEpisodesAutoScrollTimer.restart()
            } else {
                pageRoot._ugcEpisodesAutoScrolled = true
                ugcEpisodesAutoScrollTimer.retryCount = 0
            }
            return
        }
        var col = flick.contentItem ? flick.contentItem.children[0] : null
        if (!col) {
            if (ugcEpisodesAutoScrollTimer.retryCount < 10) {
                ugcEpisodesAutoScrollTimer.retryCount++
                ugcEpisodesAutoScrollTimer.restart()
            } else {
                pageRoot._ugcEpisodesAutoScrolled = true
                ugcEpisodesAutoScrollTimer.retryCount = 0
            }
            return
        }
        // 遍历 Column children，找出 _delegateModelIndex === idx 的委托项
        // 注意：Qt Quick 中 children 顺序不保证与 model 顺序一致，因此通过存储的 model 索引精确匹配
        var delegateItem = null
        for (var ci = 0; ci < col.children.length; ci++) {
            var child = col.children[ci]
            if (child && child._delegateModelIndex === idx) {
                delegateItem = child
                break
            }
        }
        if (!delegateItem) {
            if (ugcEpisodesAutoScrollTimer.retryCount < 10) {
                ugcEpisodesAutoScrollTimer.retryCount++
                ugcEpisodesAutoScrollTimer.restart()
            } else {
                pageRoot._ugcEpisodesAutoScrolled = true
                ugcEpisodesAutoScrollTimer.retryCount = 0
            }
            return
        }
        var itemTopInContent = col.y + delegateItem.y
        var itemCenterInContent = itemTopInContent + delegateItem.height / 2
        var viewportCenter = flick.height / 2
        var targetY = itemCenterInContent - viewportCenter
        var maxY = Math.max(0, flick.contentHeight - flick.height)
        targetY = Math.max(0, Math.min(targetY, maxY))
        flick.contentY = targetY
        pageRoot._ugcEpisodesAutoScrolled = true
        ugcEpisodesAutoScrollTimer.retryCount = 0
    }
    
    // 将StackLayout的索引转换为pivotTabs中的标签索引
    // 处理StackLayout中的子项可能不总是可见的情况
    function stackIndexToTabIndex(stackIndex) {
        // 如果StackLayout的index=1（选集）但选集标签不可见，回退到评论
        if (stackIndex === 1 && pagesModel.count <= 1) {
            return 0  // 回退到评论标签
        }
        // 如果StackLayout的index=2（合集）但合集标签不可见，回退到评论
        if (stackIndex === 2 && !hasUgcSeason) {
            return 0  // 回退到评论标签
        }
        for (var i = 0; i < pivotTabs.length; i++) {
            if (stackIndexOf(pivotTabs[i]) === stackIndex) return i
        }
        return 0
    }
    
    // 强制刷新 pivotTabs 属性（用于模型数据变化后触发UI更新）
    function refreshPivotTabs() {
        // 重新计算标签
        var tabs = ["评论 " + commentTotal]
        if (pagesModel.count > 1) tabs.push("选集")
        if (hasUgcSeason) tabs.push("合集")
        tabs.push("推荐")
        if (!isBangumi) tabs.push("投稿")

        // 去重：内容完全一致就不赋值，避免 pivot UI 反复刷新造成卡顿
        if (pivotTabs && pivotTabs.length === tabs.length) {
            var same = true
            for (var ti = 0; ti < tabs.length; ti++) {
                if (pivotTabs[ti] !== tabs[ti]) { same = false; break }
            }
            if (same) {
                return
            }
        }
        pivotTabs = tabs
    }

    property int rightPanelWidth: Theme.playerRightPanelWidth
    property int smallSpacing: Theme.spacingSmall
    property int mediumSpacing: Theme.spacingMedium
    property int largeSpacing: Theme.spacingLarge

    property bool isFullScreen: false
    property bool isMiniWindow: false   // 小窗播放：播放器迁入独立置顶窗口，主窗口隐藏
    property bool controlsVisible: false
    property bool cursorHidden: false   // 鼠标在播放区静止3秒后自动隐藏指针

    // ===== 互动视频（/x/stein/edgeinfo_v2）=====
    // 图谱版本，来自 playurl 的 data.interaction.graph_version；空串 = 普通视频。
    // 同一视频的所有分支片段共用同一个值，所以它也是"是不是换了视频"的判据
    property string steinGraphVersion: ""
    // **当前片段**待答的问题队列，每项 { choices: [{id, cid, option, isDefault}] }。
    // 切片段时整体清空 —— 收敛结构里"回到上一个分支、已看过的选项少一个"的
    // 题目属于新片段，只有当新片段播完才会被消费
    property var steinQuestions: []
    // 当前展示中的那组选项
    property var steinCurrentChoices: []
    property bool steinOptionsVisible: false
    // 本稿件是否互动视频（view 的 rights.is_stein_gate）。
    // 只有为真才去问剧情图版本——图谱版本 playurl 不下发，要单独请求 player 接口
    property bool isSteinGate: false
    property bool _steinGraphFetching: false
    // 切片段后等新流就绪：期间 position/duration 还是上一段的，
    // 用它挡住"已经播过触发点/已到结尾"的误判
    property bool _steinAwaitingStream: false
    // 当前片段是否已经播到结尾。**只有它为真才允许弹选项**。
    // 不能靠 position/duration 现算：刚切到新片段的一小段时间里，这两个值
    // 还是上一段的（而上一段正好停在结尾），会把"刚起播"误判成"已播完"，
    // 表现就是选完选项后分支片段根本没播、立刻又弹一遍选项
    property bool _steinSegmentEnded: false
    // 进入本片段的时刻（毫秒），切流后残留的旧 position/duration 要在这段时间内忽略
    property double _steinSegmentEnteredAt: 0
    // 结尾检测的辅助状态：上一次看到的位置、以及"位置连续没动"的 tick 数。
    // 用来兜住"position 永远差几百毫秒到不了 duration"的片源，
    // 这样主判据可以卡在真正的结尾（进度条走到 100%），不必提前 1 秒就暂停
    property int _steinLastPos: -1
    property int _steinStallTicks: 0
    // 普通视频（非互动）是否已播到结尾：只服务于进度条显示。
    // 片尾 position 常停在 duration 前几百毫秒（DASH 音视频轨终点差），
    // 时长越短这段差占比越大，播放完滑块看着明显没贴到右端
    property bool _mediaEnded: false
    property int _mediaLastPos: -1
    property int _mediaStallTicks: 0
    // 进度条显示位置（滑块 + 时间数字都用它）：
    // 拖动/seek 锁定期间用锁定值；播放已到结尾时钉到 duration ——
    // 片尾 position 常常差几百毫秒，不钉住滑块会停在 99%，而选项卡片
    // 已经弹出来了 / 视频其实已经播完，看着就像没播完。
    // 用户往回拖动会清掉这个状态（见 doSeek），所以不会长期骗人
    readonly property int displayPositionMs: {
        if (_seekDisplayMs >= 0)
            return _seekDisplayMs
        if (_steinSegmentEnded || _mediaEnded)
            return Math.max(mpvPlayer.position, mpvPlayer.duration)
        return mpvPlayer.position
    }
    // 指针隐藏走应用级 override cursor（App.setPlayerCursorHidden）：
    // MouseArea.cursorShape 依赖叠层光标解析，控制栏 visible 切换后
    // 静止鼠标下窗口光标不会重新求值，会出现指针残留不隐藏的问题
    onCursorHiddenChanged: App.setPlayerCursorHidden(cursorHidden)
    property real volume: 1.0
    property bool danmakuEnabled: true
    // 弹幕帧率限制（高刷屏节流档位）：60/100/120/144，0 = 不限制。
    // 仅刷新率 > 63Hz 的屏幕生效（60Hz 屏本就不节流）。
    // 刷新率取 FramePacer 的 DWM 权威值——QML Screen.refreshRate 在
    // Windows 走 GetDeviceCaps(VREFRESH)，高刷屏常误报 60
    property int danmakuFpsLimit: 60
    readonly property real screenRefreshRate: FramePacer.refreshRate
    property real danmakuSize: 1.0
    property real danmakuOpacity: 1.0
    property int danmakuRangeIndex: 3 // 0=1/4屏, 1=半屏, 2=3/4屏, 3=全屏（与直播一致）
    property int danmakuSpeedIndex: 1 // 0=慢, 1=中, 2=快
    property int danmakuOutlineStyle: 0 // 描边样式：0=描边 1=重墨 2=45°投影（B站三档）
    property real playbackSpeed: 1.0
    readonly property string currentSpeed: {
        var s = playbackSpeed
        if (Math.abs(s - 0.5) < 0.001) return "0.5x"
        if (Math.abs(s - 1.0) < 0.001) return "1.0x"
        if (Math.abs(s - 1.25) < 0.001) return "1.25x"
        if (Math.abs(s - 1.5) < 0.001) return "1.5x"
        if (Math.abs(s - 2.0) < 0.001) return "2.0x"
        return s.toFixed(2) + "x"
    }
    property string currentQuality: ""
    property int currentQualityId: 0
    property var qualityList: []
    // 切换清晰度/编码时保存进度，用于恢复播放位置
    property bool _switchingStream: false
    property int _savedPosition: 0
    property int _pendingSeek: 0

    // 服务器历史播放进度恢复
    property int lastPlayTime: 0          // 单位：毫秒
    property string lastPlayCid: ""
    property bool _historyRestored: false
    // 番剧/影视：已为哪个 cid 发过进度请求（videoDetailReady 可能来两次，去重）
    property string _detailCid: ""
    // 番剧/影视的续播位置（毫秒）。权威来源是 season 详情里的
    // result.user_status.progress.last_time（单位秒），由 C++ 转成毫秒放在
    // videoDetailReady 的 lastPlayTime 里。它必须绕过 loadData 的
    // "_pendingSeek = 0" 重置，所以单独存一份，loadData 里再灌回去。
    property int _pgcResumeMs: 0
    property int _lastReportedProgress: -1
    // 弹幕请求去重：记录上一次请求弹幕的 CID 和是否还在请求中
    property string _lastReqDanmakuCid: ""
    property bool _danmakuRequesting: false
    // 延迟加载弹幕：把请求计划到 mpv fileLoaded 后 1s 再触发，避免首帧解码 + 弹幕XML解析同时抢 CPU 造成画面顿一下
    property string _pendingDanmakuCid: ""

    // 心跳上报：每 15 秒同步一次播放进度到 B 站服务器
    Timer {
        id: heartbeatTimer
        interval: 15000
        repeat: true
        onTriggered: {
            if (!Login.isLoggedIn || pageRoot.aid === "" || pageRoot.cid === "") return
            if (!pageRoot.isPlaying || mpvPlayer.duration <= 0) return
            var progress = Math.floor(mpvPlayer.position / 1000)
            if (progress <= 0) return
            doReportHistory(progress, false)
        }
    }

    // 互动视频：检测片段是否播到结尾。
    //
    // **不能只靠 mpv 的 END_FILE**：libmpv 设了 keep-open=yes，播放结束时文件
    // 并不真正关闭，end-file 事件会被推迟到"切源/停止"时才发，正常播完根本
    // 收不到（playbackFinished 信号因此不触发）。这里直接看 position/duration。
    // 只要在互动视频里、且本片段还没判过结尾就一直盯着——不能等 steinQuestions
    // 到齐才启动：题目数据比播放进度晚到时会漏掉结尾判定
    Timer {
        id: steinEndTimer
        interval: 400
        repeat: true
        running: pageRoot.steinGraphVersion !== ""
                 && !pageRoot.steinOptionsVisible
                 && !pageRoot._steinAwaitingStream
                 && !pageRoot._steinSegmentEnded
        onTriggered: {
            if (!mpvPlayer) return
            var d = mpvPlayer.duration
            if (d <= 1000) return
            // 切片段后的 1.5s 内 duration/position 可能还是上一段的（停在结尾），
            // 直接比较会把刚起播判成已播完，先让新流把这两个值接管过来
            if (Date.now() - pageRoot._steinSegmentEnteredAt < 1500) return
            var p = mpvPlayer.position

            // 主判据：位置真的贴到结尾（留 60ms 容差 ≈ 一到两帧）。
            // 以前留 1.2s 余量，代价是进度条滑块会停在结尾前 1 秒多，
            // 和官方"走到头才弹选项"对不上；现在只看有没有到末尾
            if (p >= d - 60) {
                pageRoot.markSteinSegmentEnded()
                return
            }

            // 兜底：个别片源的音视频轨终点差几百毫秒，position 可能永远到不了 d。
            // 条件收紧到最后 3 秒内 + 正在播 + 没在缓冲 + 位置连续两拍没动，
            // 避免把"卡缓冲"或"用户暂停"误判成播完
            var sameAsLast = (p === pageRoot._steinLastPos)
            pageRoot._steinLastPos = p
            if (sameAsLast && mpvPlayer.playing && !mpvPlayer.buffering
                    && p >= d - 3000 && p >= d * 0.5) {
                pageRoot._steinStallTicks += 1
                if (pageRoot._steinStallTicks >= 2)
                    pageRoot.markSteinSegmentEnded()
            } else if (!sameAsLast) {
                pageRoot._steinStallTicks = 0
            }
        }
    }

    // 普通视频（非互动）的"播到结尾"检测，只用于把进度条钉到最右端。
    // 与上面的互动判尾同源：片尾 position 常停在 duration 前几百毫秒
    // （DASH 音视频轨终点差），时长越短这段差占比越明显——播完了滑块却
    // 差一截。判据不写进 mpv，纯显示层修正，不影响播放/上报逻辑
    Timer {
        id: mediaEndTimer
        interval: 400
        repeat: true
        // 位置退回中段（拖回去/重播）时也要重新跑起来，把钳制撤掉
        running: pageRoot.steinGraphVersion === ""
                 && mpvPlayer.duration > 0
                 && (!pageRoot._mediaEnded
                     || mpvPlayer.position < mpvPlayer.duration - 1500)
        onTriggered: {
            if (!mpvPlayer) return
            var d = mpvPlayer.duration
            if (d <= 1000) return
            var p = mpvPlayer.position

            if (pageRoot._mediaEnded) {
                // 已判结尾，但位置又退回去了：撤销显示钳制
                pageRoot._mediaEnded = false
                pageRoot._mediaLastPos = -1
                pageRoot._mediaStallTicks = 0
                return
            }

            // 真到末尾（留 60ms ≈ 一到两帧）
            if (p >= d - 60) {
                pageRoot._mediaEnded = true
                return
            }
            // mpv 到 EOF 会把播放停下（keep-open 保最后一帧）：位置已经在
            // 最后 1.5 秒内又停了播放，就是播完了。
            // 多带一个 p >= 1000：短时长视频刚加载时"暂停 + position=0"也满足
            // 前两个条件，会把一开场就判成播完
            if (!mpvPlayer.playing && !mpvPlayer.buffering && p >= 1000
                    && p >= d - 1500) {
                pageRoot._mediaEnded = true
                return
            }
            // 兜底：最后 3 秒内位置连续两拍没动（正在播、没缓冲）→ 认为已播完。
            // 必须"正在播"（用户手动暂停不算）且已播过半（起播阶段 position=0
            // 停滞会被短时长视频误判成播完）
            var sameAsLast = (p === pageRoot._mediaLastPos)
            pageRoot._mediaLastPos = p
            if (sameAsLast && mpvPlayer.playing && !mpvPlayer.buffering
                    && p >= d - 3000 && p >= d * 0.5) {
                pageRoot._mediaStallTicks += 1
                if (pageRoot._mediaStallTicks >= 2)
                    pageRoot._mediaEnded = true
            } else if (!sameAsLast) {
                pageRoot._mediaStallTicks = 0
            }
        }
    }

    // 控制栏自动隐藏：鼠标静止 3 秒后隐藏（暂停时保持控制栏可见，与官方行为一致）
    Timer {
        id: hideControlsTimer
        interval: 3000
        onTriggered: {
            // 豁免：悬停控制栏 / 弹出面板或菜单打开时不隐藏，继续等待
            if (controlOverlayActive()) {
                hideControlsTimer.restart()
                return
            }
            // 防护：鼠标已离开播放区时只隐藏控制栏，不藏播放区外的指针
            // 小窗模式豁免：playerHoverArea 留在页面布局里，小窗有自己的离开处理
            var mouseOutside = !pageRoot.isMiniWindow && playerHoverArea && !playerHoverArea.containsMouse
            if (mpvPlayer.playing) {
                pageRoot.controlsVisible = false
                if (!mouseOutside) pageRoot.cursorHidden = true
            } else {
                hideControlsTimer.restart()
            }
        }
    }

    // 鼠标指针自动隐藏：静止 3 秒后隐藏（控制栏还可见时随控制栏一起隐藏）
    Timer {
        id: hideCursorTimer
        interval: 3000
        onTriggered: {
            if (controlOverlayActive()) {
                hideCursorTimer.restart()
                return
            }
            // 防护：鼠标已离开播放区时不隐藏（否则会藏掉播放区外的指针）
            // 小窗模式豁免：playerHoverArea 留在页面布局里，小窗有自己的离开处理
            if (!pageRoot.isMiniWindow && playerHoverArea && !playerHoverArea.containsMouse)
                return
            if (pageRoot.controlsVisible)
                hideCursorTimer.restart()
            else
                pageRoot.cursorHidden = true
        }
    }

    // 播放区任意鼠标活动：恢复指针并重置自动隐藏计时器
    function playerMouseActivity() {
        if (pageRoot.cursorHidden) pageRoot.cursorHidden = false
        hideCursorTimer.restart()
        if (pageRoot.controlsVisible) hideControlsTimer.restart()
    }

    // ========== 小窗播放（单窗口变身方案）==========
    // 主窗口自身变身为置顶小窗（App.enterMiniPlayerMode 调整几何/最小尺寸/
    // 置顶/圆角），播放器与迷你控制层 reparent 到 main.qml 的 miniPlayerHost。
    // 同一窗口内 reparent：无渲染上下文/场景图/视频链重建，对播放器只是
    // 一次尺寸变化，播放与弹幕时间轴完全不中断。
    function enterMiniWindow() {
        if (pageRoot.isMiniWindow) return
        if (mpvPlayer.source === "" && !mpvPlayer.hasVideo) return   // 无视频时不进小窗
        if (pageRoot.isFullScreen) pageRoot.isFullScreen = false
        closePopups()
        pageRoot.controlsVisible = false
        pageRoot.cursorHidden = false
        hideControlsTimer.stop()
        hideCursorTimer.stop()

        // 小窗初始尺寸：按视频宽高比（未知时 16:9），基准宽 480
        var vw = pageRoot.actualWidth > 0 ? pageRoot.actualWidth : 16
        var vh = pageRoot.actualHeight > 0 ? pageRoot.actualHeight : 9
        var w = 480
        var h = Math.max(120, Math.round(w * vh / vw))

        // 宿主层防护：host 为空时 reparent 会把播放器挂到无窗口父项，
        // mpv itemChange 将误判"彻底离开场景"走销毁分支（白屏无声）
        if (!App.miniPlayerHost) {
            console.warn("[MiniPlayer][Diag] host is null, refusing mini mode")
            return
        }

        // 主窗口变身（C++ 完成：几何收缩/屏幕居中/置顶/圆角；信号同步触发
        // main.qml 隐藏导航与页面栈、显示宿主层）
        App.enterMiniPlayerMode(w, h)
        if (!App.miniPlayerMode) return   // 变身失败（无主窗口等），保持原状

        pageRoot.isMiniWindow = true
        // 同窗口 reparent：迷你 UI 层挂到宿主，播放器与弹幕层挂到迷你 UI 层。
        // anchors.fill: parent 绑定自动重新求值，各项填满新父级
        miniUiRoot.parent = App.miniPlayerHost
        miniUiRoot.visible = true
        mpvPlayer.parent = miniUiRoot
        videoDanmakuOverlay.parent = miniUiRoot
        mpvPlayer.z = 0
        videoDanmakuOverlay.z = 1
        console.warn("[MiniPlayer][Diag] video mini UI reparented, host window:",
                     App.miniPlayerHost.Window !== undefined ? "ok" : "?")
    }

    function exitMiniWindow() {
        if (!pageRoot.isMiniWindow) return
        // C++ 退出变身：miniPlayerModeChanged(false) 同步触发本页
        // _restoreFromMini（reparent 回页面布局）与 main.qml 恢复常规 UI，
        // 随后恢复窗口几何/最小尺寸/状态/置顶
        App.exitMiniPlayerMode()
    }

    // ===== 被覆盖 / 切走时的"冻结"（暂停但保留实例与进度）=====
    // 用在两种情况：
    //   ① 搜索结果页（全局覆盖层）盖到本页上方 → A 打开 B，A 暂停而不是关闭；
    //   ② 切换导航栏 → 页面冻结，切回来继续，不必重新起播。
    // 注意：只暂停不卸载，所以同一时刻仍可能有多个 mpv 实例（只有一个在出声）。
    property bool _suspendedByHost: false
    // 被覆盖的层数：搜索页 + 用户主页 可能同时压在上面，任一存在都不应出声
    property int _coverDepth: 0

    // 上层页面压上来 / 撤走（可嵌套计数）
    function pushCover() {
        pageRoot._coverDepth += 1
        // 被别的牌压住：简介面板是窗口级 overlay，不受本页裁剪，必须一并收起，
        // 否则会浮在新牌上面
        if (descSheet.opened) descSheet.close()
        pageRoot.suspendPlayback()
    }

    function popCover() {
        pageRoot._coverDepth = Math.max(0, pageRoot._coverDepth - 1)
        if (pageRoot._coverDepth === 0) pageRoot.resumePlayback()
    }

    function suspendPlayback() {
        if (!mpvPlayer.hasVideo) return
        if (mpvPlayer.playing) {
            _suspendedByHost = true
            mpvPlayer.pause()
        }
    }

    function resumePlayback() {
        if (!_suspendedByHost) return
        _suspendedByHost = false
        if (mpvPlayer.hasVideo && !mpvPlayer.playing) mpvPlayer.play()
    }

    // 被上层牌压住时的暂停/恢复由 CardVideo 通过 pushCover/popCover 驱动，
    // 不再监听全局的覆盖信号（overlayCover 那套已随牌堆重构删除）。

    // 小窗模式恢复：播放器与弹幕层挂回 playerLayer（videoContainer 的第一个
    // 子项，专用底层容器，叠层由声明位置保证）。任何退出路径（本页按钮/
    // 右键/Esc/窗口关闭/页面销毁）都经 miniPlayerModeChanged 到这里
    function _restoreFromMini() {
        if (!pageRoot.isMiniWindow) return
        pageRoot.isMiniWindow = false
        mpvPlayer.parent = playerLayer
        videoDanmakuOverlay.parent = playerLayer
        mpvPlayer.z = 0
        videoDanmakuOverlay.z = 0
        miniUiRoot.visible = false
        miniUiRoot.parent = pageRoot
        miniControlBar.visible = false
        pageRoot.cursorHidden = false
    }

    // 小窗内播放/暂停（与主控制栏一致：播完再点从头开始）
    function miniTogglePlay() {
        if (mpvPlayer.playing) {
            mpvPlayer.pause()
        } else if (mpvPlayer.source !== "") {
            var duration = mpvPlayer.duration > 0 ? mpvPlayer.duration
                                                  : (pageRoot.videoDuration > 0 ? pageRoot.videoDuration * 1000 : 0)
            if (duration > 0 && mpvPlayer.position >= duration - 500) {
                pageRoot.doSeek(0)
            }
            mpvPlayer.play()
        }
    }
    // 视频编码：0=AVC/H.264, 1=HEVC/H.265, 2=AV1
    property int currentCodec: Settings.videoCodec()
    readonly property var codecOptions: [
        { name: "AVC",  value: 0 },
        { name: "HEVC", value: 1 },
        { name: "AV1",  value: 2 }
    ]
    readonly property string currentCodecName: {
        if (currentCodec === 1) return "HEVC"
        if (currentCodec === 2) return "AV1"
        return "AVC"
    }

    // 音质选项：来自本次 playurl 的 dash.audio（PlayUrlManager 每解析一次就发
    // 一次 audioQualityListReady）。**不含"自动"**——自动只是客户端的兜底
    // 规则（没选过 / 选的档位不存在时按码率取最高），下拉框要直接显示当前
    // 实际生效的档位，用户才知道自己听到的是什么。
    // B 站 playurl 没有"音质"请求参数——所有档位都在 dash.audio 里一次给全，
    // 所以切音质不需要重新请求接口，直接换音频 URL（见 switchAudio）
    property var audioQualityOptions: []
    // 用户选定的音质 id（0=没选过，按自动规则走），与 AppSettings 的
    // videoAudioQuality 同步；仅用于"优先选哪档"，不用于显示
    property int audioQualityId: Settings.getInt("videoAudioQuality", 0)
    // 当前实际生效的音质 id（由 playUrlReady 的 audioId 带回来），下拉框显示它
    property int currentAudioId: 0

    // ===== 高级音质（杜比全景声 30250 / Hi-Res 无损 30251）=====
    // 只列"当前视频真的提供"的高音质档，普通档不进这个菜单。
    // Hi-Res 排在前面：两种都支持时优先它（与 C++ pickAudioStream 的默认规则一致）。
    readonly property var premiumAudioOptions: {
        var out = []
        for (var i = 0; i < audioQualityOptions.length; ++i) {
            var o = audioQualityOptions[i]
            if (o.id === 30250 || o.id === 30251)
                out.push(o)
        }
        out.sort(function(a, b) {
            return (a.id === 30251 ? 0 : 1) - (b.id === 30251 ? 0 : 1)
        })
        return out
    }
    // 当前是否正在用高音质（控制栏的音符图标据此高亮）
    readonly property bool premiumAudioActive: currentAudioId === 30250
                                               || currentAudioId === 30251

    // 设置面板「选择音质」直接列全部档位（含杜比全景声 / Hi-Res 无损）。
    // 两处入口不会不同步：都走 switchAudio()，最终以 playUrlReady 带回的
    // currentAudioId 为准 —— 设置面板按它选中，控制栏图标也按它高亮；
    // 选高音质后 switchAudio 只置 premiumAudioEnabled 这个开关（不记具体档位），
    // 保证下次遇到两种高音质都支持的视频时仍优先 Hi-Res。

    // 视频信息浮层
    property bool showVideoInfo: false
    property int actualWidth: 0
    property int actualHeight: 0
    property string actualVideoCodec: ""
    property string actualVideoFormat: ""
    property string actualContainerFormat: ""
    property real actualFps: 0
    property real actualVideoBitrate: 0
    property real actualAudioBitrate: 0
    property string actualAudioCodec: ""
    // 解码路径：实际生效的硬解后端（"no" = 软解）与解码后的像素格式
    property string actualHwdec: ""
    property string actualPixelFormat: ""
    property string actualPath: ""

    // 视频信息浮层里的"解码方式"文案：
    //   hwdec-current = 实际生效的硬解后端（d3d11va / dxva2 / vulkan…），"no" = 软解；
    //   后面附解码后的像素格式（硬解时是 nv12/p010 等 GPU 侧格式）
    function decodeSummary() {
        var hw = pageRoot.actualHwdec
        var s = (!hw || hw === "no") ? "软件解码 (CPU)" : ("硬件解码 · " + hw)
        if (pageRoot.actualPixelFormat !== "")
            s += " · " + pageRoot.actualPixelFormat
        return s
    }

    // 弹幕速度倍率映射：0=慢(0.7x), 1=中(1.0x), 2=快(1.4x)
    function _danmakuSpeedScale(idx) { return [0.7, 1.0, 1.4][idx] || 1.0 }

    // 同步倍速到底层 mpv
    onPlaybackSpeedChanged: {
        if (mpvPlayer) mpvPlayer.speed = playbackSpeed
    }

    // 联合投稿：优先解析 C++ 传来的原始 staff JSON
    //（QVariantMap 转换会丢 title，原文字节才是可靠的）
    function applyVideoAuthors(detail) {
        var arr = []
        if (detail.staffJson && detail.staffJson.length > 2) {
            try {
                var parsed = JSON.parse(detail.staffJson)
                if (parsed && parsed.length > 0) arr = parsed
            } catch (e) {
                console.warn("[Authors] parse staffJson failed:", e)
            }
        }
        if (arr.length === 0 && detail.staff && detail.staff.length > 0)
            arr = detail.staff

        if (arr.length > 0) {
            var list = []
            for (var i = 0; i < arr.length; i++) {
                var s = arr[i] || {}
                list.push({
                    mid: String(s.mid || ""),
                    name: s.name || "",
                    face: s.face || "",
                    // 身份：staff[].title（UP主/参演/配音…）
                    title: s.title || s.role || "",
                    vip: !!(s.vip && s.vip.status === 1),
                    verify: (s.official && s.official.type !== undefined) ? s.official.type : -1
                })
            }
            pageRoot.videoAuthors = list
            pageRoot.isJointVideo = true
        } else {
            pageRoot.videoAuthors = [{
                mid: String(detail.ownerMid || ""),
                name: detail.ownerName || "",
                face: detail.ownerFace || "",
                title: "",
                vip: pageRoot.upVipType > 0,
                verify: (detail.ownerVerify === undefined ? -1 : detail.ownerVerify)
            }]
            pageRoot.isJointVideo = false
        }
        try {
            if (detail.bvid)
                Api.getVideoTags(detail.bvid)
        } catch (e) {
            console.warn("[VideoPlayerPage] request tags failed:", e)
        }
    }

    function formatFans(num) {
        var n = parseInt(num, 10) || 0
        if (n >= 100000000) return (n / 100000000).toFixed(1) + "亿粉丝"
        if (n >= 10000) return (n / 10000).toFixed(1) + "万粉丝"
        return n + "粉丝"
    }

    // 切换视频编码：设置抽屉的「视频解码格式」下拉调用。
    // 换编码要重新取 playurl（服务器按 encode 下发不同的流），所以先记下
    // 当前进度再重新请求，由 playUrlReady 走既有的续播逻辑。
    function switchCodec(code) {
        if (code === pageRoot.currentCodec) return
        pageRoot.currentCodec = code
        Settings.setInt("videoCodec", code)
        if (pageRoot.aid === "" || pageRoot.cid === "") return
        pageRoot._savedPosition = mpvPlayer.position
        pageRoot._switchingStream = true
        heartbeatTimer.stop()
        // 番剧走 PGC 专用接口，普通视频走 UGC 接口
        if (pageRoot.isBangumi && pageRoot.epId) {
            // 用户显式切换编码 → 按传入 exact qn 发请求（forceMaxQuality=false），
            // 若 Only-FLV 下服务器拿不到 exact encode 会回退真实 quality，
            // playUrlReady 会校正显示
            PlayUrlManager.getSeasonPlayUrl(
                pageRoot.cid, pageRoot.currentQualityId,
                pageRoot.epId, pageRoot.seasonType,
                pageRoot.bvid, pageRoot.aid,
                false /* forceMaxQuality */,
                pageRoot.seasonId || "")
        } else {
            PlayUrlManager.getPlayUrl(pageRoot.aid, pageRoot.cid, pageRoot.currentQualityId)
        }
    }

    // 切换音质：dash.audio 里已经把全部档位都给了，所以不用重新请求接口，
    // 直接让 PlayUrlManager 从缓存里换一条音频 URL 重发 playUrlReady。
    // 视频轨按当前清晰度从缓存里挑回来，续播走 _switchingStream 那套
    function switchAudio(audioId) {
        if (pageRoot.aid === "" || pageRoot.cid === "") return
        // 高音质（30250/30251）只记"开过"这个开关，不记具体档位：
        // 下次遇到同时支持两种高音质的视频，才能按约定优先 Hi-Res
        // （具体取舍在 PlayUrlManager::pickAudioStream 的 premium 分支里）
        var isPremium = (audioId === 30250 || audioId === 30251)
        Settings.setBool("premiumAudioEnabled", isPremium)
        pageRoot.audioQualityId = isPremium ? 0 : audioId
        Settings.setInt("videoAudioQuality", isPremium ? 0 : audioId)
        // 当前已经是这一档：不必重载播放器
        if (audioId === pageRoot.currentAudioId) return
        pageRoot._savedPosition = mpvPlayer.position
        pageRoot._switchingStream = true
        heartbeatTimer.stop()
        PlayUrlManager.switchAudioQualityFromCache(audioId, pageRoot.currentQualityId)
    }

    // 控制栏"高音质"菜单里点了某一档：
    //   · 点的不是当前这档 → 切过去（并记住"默认开高音质"）
    //   · 点的正是当前这档 → 视为关闭，回到标准档（自动挑最高标准音质）
    function selectPremiumAudio(audioId) {
        if (pageRoot.aid === "" || pageRoot.cid === "") return
        if (pageRoot.currentAudioId === audioId) {
            pageRoot.switchAudio(0)
            return
        }
        pageRoot.switchAudio(audioId)
    }

    // 选择字幕轨：index = -1 关闭字幕（保留已加载的轨道、不重新下载，
    // 只是让 mpv 不渲染），>=0 为 subtitleTracks 的下标
    function selectSubtitle(index) {
        if (index < 0) {
            pageRoot.currentSubtitleIndex = -1
            mpvPlayer.setSubtitleVisible(false)
            return
        }
        var t = pageRoot.subtitleTracks[index]
        if (!t) return
        pageRoot.currentSubtitleIndex = index
        // 诊断日志：字幕串视频时靠它核对 URL 归属
        //（服务端对异常请求会返回毫不相干的占位字幕）
        console.log("[VideoPlayerPage] subtitle picked:",
                    "index=" + index,
                    "title=" + (t.title || ""),
                    "url=" + String(t.url).substring(0, 80))
        // sub-add 带 select 标志，加载即切到该轨并显示；
        // title 仅用于 mpv 内部标识轨道
        mpvPlayer.addSubtitleTrack(t.url, t.title || t.lang || "")
    }

    // 设置抽屉「字幕」下拉的候选：第 0 项固定是"关闭字幕"，
    // 其余按 subtitleTracks 顺序；没字幕时只有一个"关闭字幕"且控件禁用
    function subtitleComboLabels() {
        var arr = ["关闭字幕"]
        var tracks = pageRoot.subtitleTracks
        for (var i = 0; i < tracks.length; ++i) {
            var t = tracks[i] || {}
            var name = t.title || t.lang || ""
            if (name === "") name = "字幕 " + (i + 1)
            arr.push(name)
        }
        return arr
    }

    // ============================================================
    // 评论区图片排布（参照 PiliPlus ImageGridView._calcGridInfo）
    // 与 CommentPanel.qml 中的同名函数保持一致，改动请两边同步。
    // ============================================================
    // 对齐 PiliPlus：列数（4 张 2 列 / 其余多图 3 列）、单图按原始宽高比不裁剪、
    // 长图裁剪锚点改为顶部。有意保留的差异：圆角 6、4 张时单元格取半宽。
    // 间距取 4，与动态正文的 dynamicImageSpacing 一致（原来 8 偏大）
    readonly property int commentImageSpacing: 4
    readonly property real commentImageMaxRatio: 2.6

    // 网格列数。PiliPlus 内部把「2 张」的 column 记作 3、再单独把单元格取成半宽，
    // 实际效果就是一行 2 张；这里直接按实际行数写，列数才与单元格宽度自洽。
    //   1 张 -> 1 列；2 张 / 4 张 -> 2 列；其余多图 -> 3 列
    function commentGridColumns(count) {
        if (count <= 1) return 1
        if (count === 2 || count === 4) return 2
        return 3
    }

    function commentSquareCellSize(containerWidth, count) {
        var cols = pageRoot.commentGridColumns(count)
        var usable = containerWidth - pageRoot.commentImageSpacing * (cols - 1)
        return Math.max(1, Math.floor(usable / cols))
    }

    function commentSingleImageSize(containerWidth, origWidth, ratioHW) {
        if (containerWidth <= 0) return Qt.size(100, 100)
        var ratio = ratioHW > 0 ? ratioHW : 1
        var ratioWH = 1 / ratio
        var base = (containerWidth - pageRoot.commentImageSpacing * 2) / 3
        var outW
        if (ratioWH > 1.45) {
            outW = containerWidth
        } else if (ratioWH >= 1 || (ratio > 1 && ratio < 1.5)) {
            outW = 2 * base
        } else {
            outW = 1.5 * base
        }
        if (origWidth > 0) outW = Math.min(outW, origWidth)
        outW = Math.max(1, Math.min(outW, containerWidth))
        var outH = outW * Math.min(ratio, pageRoot.commentImageMaxRatio)
        return Qt.size(outW, Math.max(1, outH))
    }

    function commentCellSize(containerWidth, count, origWidth, ratioHW) {
        if (count <= 1) return pageRoot.commentSingleImageSize(containerWidth, origWidth, ratioHW)
        var s = pageRoot.commentSquareCellSize(containerWidth, count)
        return Qt.size(s, s)
    }

    // ===== 评论区布局诊断（2026-10-31 加，用于定位"偶发错乱"）=====
    //
    // 现象：特定视频的某几条评论必定错位 —— 用户名与正文之间大片空白、
    // 操作栏叠到相邻评论上；展开再折叠楼中楼后自行恢复；**未展开也会复现**。
    //
    // 关键：正文、操作栏都在**头像行 RowLayout 内部**的 ColumnLayout 里，
    // 只看 commentItemLayout 的直接子项根本看不到它们（只有 RowLayout 和
    // 楼中楼容器两项），所以这里递归 3 层。
    //
    // 三种异常：
    //   · diff   ：容器高 ≠ 内容所需高（>0 下方留白，<0 内容溢出压到下一项）
    //   · OVERLAP：相邻子项上下重叠
    //   · GAP    ：相邻子项之间异常大空隙（>48px；正常间距最大是正文的 14px）
    property int _cmtDiagCount: 0
    property double _cmtDiagWindowEnd: 0

    function _cmtNodeName(node) {
        return String(node).split("(")[0]
                .replace(/_QMLTYPE_\d+/, "")
                .replace(/^QQuick/, "")
    }

    function diagCommentLayout(item, layout, model, tag) {
        if (!item || !layout || !model) return
        if (!layout.children || layout.children.length === 0) return
        if (layout.implicitHeight === undefined || layout.width <= 0) return

        var need = layout.implicitHeight + 16
        var diff = item.height - need
        var lines = []
        var overlap = false
        var hasGap = false

        // 递归收集（最多 4 层）：顺便检查重叠与异常空隙
        var walk = function (node, depth) {
            var name = pageRoot._cmtNodeName(node)
            // 只有垂直容器才有"上下依次排列"的语义。Row/RowLayout 的子项 y
            // 相同是正常的横向排列；Rectangle 里套 MultiEffect 这类覆盖式嵌套
            // 也是 y=0 —— 对它们判重叠全是误报（2026-10-31 实测：ad03a27 布局
            // 完全正常却被标 OVERLAP，就是因为头像与右侧 ColumnLayout 同为 y=0）
            var vertical = name.indexOf("Column") >= 0
            var cs = node.children || []
            var prevBottom = -1
            var pad = ""
            for (var p = 0; p < depth; p++) pad += " ";
            for (var i = 0; i < cs.length; i++) {
                var k = cs[i]
                if (!k || k.visible === false) continue
                var gap = 0
                if (vertical) {
                    gap = prevBottom >= 0 ? (k.y - prevBottom) : 0
                    if (prevBottom > k.y + 1) overlap = true
                    if (gap > 48) hasGap = true
                }
                if (lines.length < 40) {
                    lines.push(pad + pageRoot._cmtNodeName(k)
                               + "{y" + Math.round(k.y)
                               + ",h" + Math.round(k.height)
                               + ",ih" + Math.round(k.implicitHeight)
                               + (gap > 48 ? ",GAP" + Math.round(gap) : "") + "}")
                }
                prevBottom = k.y + k.height
                if (depth < 3) walk(k, depth + 1)
            }
        }
        walk(layout, 0)

        // 三项都正常才安静返回（正常评论零日志开销）
        if (Math.abs(diff) <= 2 && !overlap && !hasGap) return

        var now = Date.now()
        if (now > pageRoot._cmtDiagWindowEnd) {
            pageRoot._cmtDiagWindowEnd = now + 5000
            pageRoot._cmtDiagCount = 0
        }
        if (pageRoot._cmtDiagCount >= 6) return   // 一屏多个坏项时限流，别刷屏
        pageRoot._cmtDiagCount += 1

        console.warn("[CommentLayout] " + tag
                     + (overlap ? " OVERLAP" : "")
                     + " rpid=" + (model.rpid || "?")
                     + " user=" + (model.uname || "?")
                     + " | w=" + Math.round(item.width)
                     + " h=" + Math.round(item.height)
                     + " need=" + Math.round(need)
                     + " diff=" + Math.round(diff)
                     + " layoutH=" + Math.round(layout.height)
                     + " layoutIH=" + Math.round(layout.implicitHeight)
                     + " | pics=" + pageRoot.commentPicCount(model.pictures)
                     + " replies=" + (model.count || 0)
                     + (model.repliesExpanded ? "+expanded" : "")
                     + (hasGap ? " HATGAP" : "")
                     + " | " + lines.join(" "))
    }

    // 方形缩略图的裁剪锚点。
    // B 站图床 "@<w>w_<h>h_<anchor>.jpg" 的 anchor 实测（fix3/cdn_crop_probe*.py 逐像素定位）：
    //   1e_1c = 居中；1e_2c = 左上；1e_3c = 右下
    // 锚点是**服务端**裁剪，客户端再设 verticalAlignment 也救不回来 —— 所以必须在这里选对。
    //   竖图/方图（高 >= 宽）在方形格子里有多余的纵向空间 -> 取顶部(1e_2c)，
    //     否则会像官方预设那样把头部、正文开头居中裁掉；
    //   横图（高 < 宽）纵向没有余量，纵向锚点毫无意义，而 1e_2c 会连带变成「靠左裁」，
    //     所以横图继续用居中(1e_1c)。
    function commentCropAnchor(pic) {
        if (pic && pic.width > 0 && pic.height > 0 && pic.height >= pic.width) return "1e_2c"
        return "1e_1c"
    }

    // crop=false -> "@<w>w.jpg" 保持原始比例；crop=true -> 服务端按 commentCropAnchor 裁成目标尺寸。
    // 动图必须取原图，追加 @ 转换参数会被 CDN 按静态 jpg 返回，只剩第一帧。
    function commentThumbUrl(pic, width, height, crop) {
        if (!pic || !pic.imgSrc) return ""
        var src = pic.imgSrc
        if (pic.isAnimated) return src
        if (src.indexOf("@") >= 0) return src
        var w = Math.max(1, Math.round(width * 5))
        if (!crop) return src + "@" + w + "w.jpg"
        var h = Math.max(1, Math.round(height * 5))
        return src + "@" + w + "w_" + h + "h_" + pageRoot.commentCropAnchor(pic) + ".jpg"
    }

    // ListModel 把 QVariantList 封装成了 QQmlListModel，用 count/get(index) 访问
    function commentPicCount(pics) {
        if (!pics) return 0
        if (pics.count !== undefined) return pics.count
        if (pics.length !== undefined) return pics.length
        return 0
    }

    function commentPicAt(pics, idx) {
        if (!pics) return {}
        if (pics.get !== undefined) {
            var item = pics.get(idx)
            return item || {}
        }
        if (pics[idx] !== undefined) return pics[idx] || {}
        return {}
    }

    function escapeHtml(str) {
        return String(str).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    // 用候选用户名集合切分楼中楼的"回复 @xxx"前缀：优先在候选集合中做最长前缀
    // 匹配（候选 = 根评论作者 + 已加载子评论作者，服务端不单独下发被回复者），
    // 匹配失败再回退到首个冒号启发式。返回 {prefix, rest} 或 null。
    function splitReplyPrefix(content, candidateNames) {
        if (!content || !content.startsWith("回复 @")) return null
        var after = content.substring(4) // "@xxx..." 部分
        // 最长前缀匹配：昵称可含任意字符（包括冒号/空格），最长优先避免截断
        var best = -1
        if (candidateNames && candidateNames.length > 0) {
            for (var i = 0; i < candidateNames.length; i++) {
                var n = candidateNames[i]
                if (!n || n.length < 1) continue
                if (after.startsWith("@" + n) && n.length > best) {
                    best = n.length
                }
            }
        }
        if (best >= 0) {
            // 吃掉紧随其后的可选"空格+冒号+空格"分隔组合（实测真实格式
            // 为"回复 @名字 :正文"，冒号前带一个空格，冒号可全角/半角）
            var rest = content.substring(4 + best + 1)
            var consumed = 0
            while (rest.length > consumed && rest[consumed] === " ") consumed++
            if (rest.length > consumed && (rest[consumed] === "：" || rest[consumed] === ":")) consumed++
            while (rest.length > consumed && rest[consumed] === " ") consumed++
            rest = rest.substring(consumed)
            return { prefix: content.substring(0, 4 + best + 1 + consumed), rest: rest }
        }
        // 回退：首个冒号（含位置取最早出现的，修复半角分隔符+正文含全角冒号时
        // 误把正文切进前缀的缺陷）
        var idx1 = content.indexOf("：")
        var idx2 = content.indexOf(":")
        var idx = -1
        if (idx1 >= 0 && idx2 >= 0) idx = Math.min(idx1, idx2)
        else idx = Math.max(idx1, idx2)
        if (idx < 0) return null
        return { prefix: content.substring(0, idx + 1), rest: content.substring(idx + 1) }
    }

    // 取评论的 @提及名单。主评论经 ListModel 存储时数组角色会失效
    //（数组被转成嵌套模型对象，.length 失效），统一序列化为 atNamesJson
    // 字符串；楼中楼经 repliesJson JSON 往返，atNames 可能仍是数组（旧
    // 数据）或 atNamesJson（新发评论），两者兼容。
    function atNamesOf(m) {
        if (!m) return []
        if (m.atNamesJson !== undefined && m.atNamesJson !== null) {
            return JSON.parse(m.atNamesJson || "[]")
        }
        return m.atNames || []
    }

    // 评论正文富文本渲染 —— 统一委托 GlobalState.formatCommentRichText。
    //
    // 旧实现是 4 个正则函数串行在"已生成的 HTML"上跑
    //（replaceJumpUrls → replaceTimeStamps → replaceAtMentions → replaceEmotesInHtml，
    //  见 git 历史）。它有两个根因缺陷：
    //   1) 把服务端下发的全部 jump_url 无差别染蓝。实测 54 条 jump_url 中
    //      36 条（67%）是"词搜索热词"——正文里的普通词语被服务端登记成可跳转项，
    //      唯一判据是 extra.is_word_search，而旧实现把它丢了：该染的没染、
    //      不该染的全蓝。
    //   2) 在结果 HTML 上二次跑正则，先插入的 <a> 标题会被后续正则再次匹配，
    //      生成嵌套 <a> 标签。
    // 新实现只在原始纯文本上扫一遍：服务端 token 优先查表、泛化正则垫底。
    //
    // 参数 jumpUrlInfos：content.jump_url 的完整信息表
    //        （{原文: {title, isWordSearch, appUrlSchema, prefixIcon, ...}}），
    //        不再是旧版的 {原文: 标题} 字符串表。
    // 参数 atNameToMid：正文 @提及的 用户名 -> mid，有 mid 才能点击跳转主页。
    // 本组件持有播放器上下文，故 hasPlayer=true：时间戳在
    // 校验（数字边界 + 不超视频时长）通过后才生成可点击链接。
    function formatCommentContent(content, emotes, isReply, jumpUrlInfos, candidateNames, atNameToMid) {
        var prefixHtml = ""
        var body = content || ""
        if (isReply) {
            // 楼中楼"回复 @xxx："前缀用次要色单独显示（前缀切分逻辑保留原实现）
            var sp = pageRoot.splitReplyPrefix(body, candidateNames)
            if (sp) {
                prefixHtml = '<span style="color:' + FluTheme.fontSecondaryColor + ';">'
                           + pageRoot.escapeHtml(sp.prefix) + '</span>'
                body = sp.rest
            }
        }
        var bodyHtml = GlobalState.formatCommentRichText(body, emotes, {}, atNameToMid, jumpUrlInfos, {
            linkColor: "#00A1D6",
            hasPlayer: true,
            durationMs: pageRoot.videoDuration > 0 ? pageRoot.videoDuration * 1000 : 0,
            showPrefixIcon: true
        })
        if (prefixHtml === "") return bodyHtml
        return prefixHtml + '<span style="color:' + FluTheme.fontPrimaryColor + ';">' + bodyHtml + '</span>'
    }

    // 分段版正文 —— 给 CommentRichText 用（原因同 CommentPanel.commentSegmentsOf：
    // 动态表情必须切成独立段才能交给 AnimatedImage 播）。
    // 参数与 formatCommentContent 一致，hasPlayer / durationMs 也照传，
    // 所以时间戳在本页仍旧可点。
    function commentSegmentsOf(content, emotes, isReply, jumpUrlInfos, candidateNames, atNameToMid) {
        var prefixHtml = ""
        var body = content || ""
        if (isReply) {
            var sp = pageRoot.splitReplyPrefix(body, candidateNames)
            if (sp) {
                prefixHtml = '<span style="color:' + FluTheme.fontSecondaryColor + ';">'
                           + pageRoot.escapeHtml(sp.prefix) + '</span>'
                body = sp.rest
            }
        }
        var segs = GlobalState.formatCommentSegments(body, emotes, {}, atNameToMid, jumpUrlInfos, {
            linkColor: "#00A1D6",
            hasPlayer: true,
            durationMs: pageRoot.videoDuration > 0 ? pageRoot.videoDuration * 1000 : 0,
            showPrefixIcon: true
        })
        if (prefixHtml === "") return segs
        var out = segs.slice()
        if (out.length > 0 && out[0].t === "text") {
            out[0] = { t: "text", html: prefixHtml + out[0].html, breakAfter: out[0].breakAfter }
        } else {
            out.unshift({ t: "text", html: prefixHtml, breakAfter: false })
        }
        return out
    }

    // 取评论的 jump_url 完整信息表。ListModel 存嵌套 map 时角色会失效
    //（m.jumpUrlInfos[key] 取不到值），故 C++ 侧另导出 jumpUrlInfosJson 字符串，
    // 与既有 atNamesJson 同一套路；楼中楼经 JSON 往返后可能已是对象，两者兼容。
    function jumpInfosOf(m) {
        if (!m) return {}
        if (m.jumpUrlInfosJson !== undefined && m.jumpUrlInfosJson !== null) {
            try { return JSON.parse(m.jumpUrlInfosJson || "{}") } catch (e) { return {} }
        }
        return m.jumpUrlInfos || {}
    }

    // 取评论的 @提及 用户名 -> mid 映射（同上，JSON 字符串往返）
    function atMidMapOf(m) {
        if (!m) return {}
        if (m.atNameToMidJson !== undefined && m.atNameToMidJson !== null) {
            try { return JSON.parse(m.atNameToMidJson || "{}") } catch (e) { return {} }
        }
        return m.atNameToMid || {}
    }

    // 评论图片预览
    property bool commentImagePreviewVisible: false
    property var commentPreviewImages: []
    property int commentPreviewIndex: 0

    function openCommentImagePreview(images, startIndex) {
        if (!images || pageRoot.commentPicCount(images) === 0) return
        pageRoot.commentPreviewImages = images
        pageRoot.commentPreviewIndex = Math.max(0, Math.min(startIndex, pageRoot.commentPicCount(images) - 1))
        pageRoot.commentImagePreviewVisible = true
    }

    function closeCommentImagePreview() {
        pageRoot.commentImagePreviewVisible = false
        pageRoot.commentPreviewImages = []
        pageRoot.commentPreviewIndex = 0
    }

    function previewCurrentImageSource() {
        var pic = pageRoot.commentPicAt(pageRoot.commentPreviewImages, pageRoot.commentPreviewIndex)
        return GlobalState.fixImageUrl(pic.imgSrc || "")
    }

    function previewCurrentImageIsAnimated() {
        var pic = pageRoot.commentPicAt(pageRoot.commentPreviewImages, pageRoot.commentPreviewIndex)
        return pic.isAnimated || false
    }

    function previewNextImage() {
        var count = pageRoot.commentPicCount(pageRoot.commentPreviewImages)
        if (count <= 1) return
        pageRoot.commentPreviewIndex = (pageRoot.commentPreviewIndex + 1) % count
    }

    function previewPrevImage() {
        var count = pageRoot.commentPicCount(pageRoot.commentPreviewImages)
        if (count <= 1) return
        pageRoot.commentPreviewIndex = (pageRoot.commentPreviewIndex - 1 + count) % count
    }

    property ListModel danmakuList: ListModel {}
    property int danmakuIndex: 0
    property int lastDanmakuTime: 0
    property int _lastTickTime: -1

    // 抽屉面板几何（视频简介 / 播放设置共用）：从右侧滑入，宽度正好盖住右侧栏
    //   · 宽度 = 右侧栏宽 + 「页面右边缘 → 窗口右边缘」的空隙，等于从评论区左边缘
    //     一直到窗口右边，视觉上不多不少压住评论区
    //   · 高度与纵向位置 = 视频页本身的范围（不是整窗），面板顶不会高过卡片顶
    // 全部用 mapToItem 实时量，所以换分辨率、改系统缩放、拖窗口都能跟着变。
    function applyDrawerGeometry() {
        var win = pageRoot.Window
        if (!win || win.width <= 0 || win.height <= 0) return

        var pageTop = pageRoot.mapToItem(null, 0, 0).y
        // 直接量右侧栏的左边缘，而不是"rightPanelWidth + 卡片右边距"倒推：
        // 布局 spacing、卡片 border、圆角都会带来误差，之前"热"字还能露出一点
        // 就是这些误差累积的。再向左多盖 6px —— 多出的部分落在左列的右边缘
        // 空白上，看不出接缝，但能保证评论区左边缘一定被压住。
        var panelLeft = rightPanel.mapToItem(null, 0, 0).x
        var w = Math.round(win.width - panelLeft) + 6
        var sheets = [descSheet, settingsSheet]
        for (var i = 0; i < sheets.length; ++i) {
            var s = sheets[i]
            if (!s) continue
            s.size = w
            if (s.opened) {
                s.width = w
                s.height = pageRoot.height
                s.y = pageTop
            }
        }
    }

    function openDescSheet() {
        applyDrawerGeometry()
        // FluSheet 的 Right 分支会把 height 绑到整窗高、y 归 0；随后再改成
        // "贴住视频页"的范围（enter 动画只动 x，不会覆盖 y/height）
        descSheet.open(FluSheetType.Right)
        descSheet.height = pageRoot.height
        descSheet.y = pageRoot.mapToItem(null, 0, 0).y
    }

    function openSettingsSheet() {
        // 先收掉其它浮层，否则菜单的关闭动画会和抽屉的滑入叠在一起
        closePopups()
        applyDrawerGeometry()
        // 抽屉是常驻实例，下拉框不会自己跟着状态变：每次打开同步一次
        settingsSheet.syncCombos()
        // 空降昵称：拉一次服务器上的当前值（C++ 内部每会话只请求一次），
        // 再用缓存值回填输入框（用户上次改过就一直显示）
        SponsorBlockManager.fetchUsername()
        if (sponsorNameField)
            sponsorNameField.text = pageRoot.sponsorNameForDisplay(SponsorBlockManager.userName)
        // 提交表单：已填的起止时间原样保留（用户会在两次打开之间拖进度取终点）
        settingsSheet.prepareSponsorForm()
        settingsSheet.open(FluSheetType.Right)
        settingsSheet.height = pageRoot.height
        settingsSheet.y = pageRoot.mapToItem(null, 0, 0).y
    }

    // 服务端在"没设过昵称"时会把 64 位公开 ID 当名字返回。那不是用户设的
    // 昵称：塞进输入框既不美观，又会被 maximumLength: 32 截断成一串乱码，
    // 用户一点保存就存进了这个截断串。所以这种情况一律按"未设置"处理
    function sponsorNameForDisplay(name) {
        if (!name) return ""
        return /^[0-9a-f]{64}$/i.test(name) ? "" : name
    }

    // 保存排行榜昵称（空降助手社区服务器侧的显示名，与 B 站账号无关）
    function saveSponsorName() {
        var name = sponsorNameField.text.trim()
        if (name === "") {
            pageInfoBar.showInfo("留空将保持默认名（公开 ID）")
            return
        }
        if (name.length > 32) {
            pageInfoBar.showWarning("昵称最多 32 个字符")
            return
        }
        SponsorBlockManager.setUsername(name)
    }

    function closePopups() {
        if (volumePopup.opened) volumePopup.close()
        // 章节菜单与顶部设置抽屉二选一：同时开会互相重叠。
        // 本函数由各菜单的 onAboutToShow 调用，此刻自身 opened 仍为 false，
        // 所以 close() 只会影响另一个，不会把自己关掉
        if (chapterMenu.opened) chapterMenu.close()
        if (sponsorSkipMenu.opened) sponsorSkipMenu.close()
        // 抽屉挂在窗口 overlay 上，不受本页裁剪；页面隐藏/停止播放时
        // 必须主动关闭，否则会留在屏幕上盖住新页面
        //（存在性判断：根对象初始化期间 id 可能还没创建）
        if (descSheet && descSheet.opened) descSheet.close()
        if (settingsSheet && settingsSheet.opened) settingsSheet.close()
    }

    // 自动隐藏豁免：鼠标悬停在控制栏区域内，或任一弹出面板/菜单
    //（音量、播放设置抽屉、倍速/清晰度菜单，含面板内的下拉框）打开时，
    // 控制栏与鼠标指针均不进入自动隐藏
    function controlOverlayActive() {
        return controlBarHover.hovered
            // 顶部渐变阴影/章节键悬停（仅控制栏可见期间豁免：阴影已隐藏时
            // 该区域按普通播放区处理，鼠标静止后照常隐藏指针）。
            // 设置键也在同一块阴影里，一并被覆盖
            || (pageRoot.controlsVisible && topShadowHover.hovered)
            || chapterMenu.opened          // 章节选择菜单打开时不隐藏
            || sponsorSkipMenu.opened      // 跳过类型菜单打开时不隐藏
            || settingsSheet.opened        // 播放设置抽屉打开时不隐藏
            || volumePopup.opened
            || speedMenu.opened || qualityMenu.opened
            || danmakuInput.activeFocus     // 弹幕输入中不隐藏（失焦即恢复倒计时）
            || colorPickerDialogOpen()       // 取色对话框为模态（挂窗口 Overlay），
                                             // 鼠标事件到不了播放区，必须豁免隐藏
    }

    // FluColorPicker 未暴露内部弹窗的 opened 状态：从其实例的非可视
    // 子对象（resources，兜底扫 data）里找到 Popup 动态读取 opened。
    // 该函数由定时器轮询调用，无需绑定响应
    function colorPickerDialogOpen() {
        var lists = []
        try { lists.push(danmakuColorPicker.resources) } catch (e) {}
        try { lists.push(danmakuColorPicker.data) } catch (e) {}
        for (var k = 0; k < lists.length; k++) {
            var res = lists[k]
            if (!res || !res.length) continue
            for (var i = 0; i < res.length; i++) {
                var r = res[i]
                if (r && "opened" in r)
                    return r.opened
            }
        }
        return false
    }

    function onVideoDanmakuLoaded(list) {
        // 请求完成：清除去重标记（让下一次不同 CID 可以正常请求）
        pageRoot._danmakuRequesting = false
        pageRoot.danmakuList.clear()
        pageRoot.danmakuIndex = 0
        pageRoot.lastDanmakuTime = 0
        pageRoot._lastTickTime = -1
        if (videoDanmakuOverlay) videoDanmakuOverlay.clear()

        for (var i = 0; i < list.length; i++) {
            var item = list[i]
            // B站弹幕类型：1/2/3都是滚动弹幕，4=底部，5=顶部，6=定位，7=高级，8=字幕
            var dType = parseInt(item.type, 10)
            if (dType === 2 || dType === 3) dType = 1
            pageRoot.danmakuList.append({
                text: item.text,
                timestamp: item.timestamp,
                type: dType,
                color: item.color,
                author: item.author,
                fontSize: item.fontSize
            })
        }

        pageRoot.startDanmakuTimer()
    }

    property var danmakuTimer: null

    Timer {
        id: danmakuTimer
        interval: 80
        repeat: true
        running: pageRoot.danmakuEnabled && pageRoot.danmakuList.count > 0
        onTriggered: pageRoot.tickDanmaku()
    }

    function startDanmakuTimer() {
    }

    function stopDanmakuTimer() {
        danmakuTimer.stop()
    }

    function tickDanmaku() {
        if (!pageRoot.danmakuEnabled) return
        if (!pageRoot.isPlaying) return
        if (pageRoot.danmakuList.count === 0) return

        mpvPlayer.updatePosition()
        var currentTime = mpvPlayer.position
        if (currentTime === pageRoot._lastTickTime) return
        pageRoot._lastTickTime = currentTime

        // 检测跳转
        var diff = currentTime - pageRoot.lastDanmakuTime
        if (diff < -1000 || diff > 10000 || pageRoot.lastDanmakuTime === 0) {
            if (pageRoot.lastDanmakuTime !== 0) {
                if (videoDanmakuOverlay) videoDanmakuOverlay.clear()
            }
            pageRoot.danmakuIndex = _findDanmakuIndex(currentTime)
            pageRoot.lastDanmakuTime = currentTime
            if (pageRoot.lastDanmakuTime === 0) {
                pageRoot.lastDanmakuTime = currentTime
            }
            return
        }

        var startTime = pageRoot.lastDanmakuTime
        var endTime = currentTime
        var count = 0
        var maxPerTick = 8

        for (var i = pageRoot.danmakuIndex; i < pageRoot.danmakuList.count && count < maxPerTick; i++) {
            var danmaku = pageRoot.danmakuList.get(i)

            if (danmaku.timestamp > endTime) {
                break
            }

            if (danmaku.timestamp >= startTime) {
                if (videoDanmakuOverlay) {
                    // 透传 fontSize：B站 XML 字号字段（25=普通 18=小字），overlay 内换算缩放
                    videoDanmakuOverlay.addDanmaku(danmaku.text, danmaku.color, danmaku.type, danmaku.fontSize)
                }
                count++
            }

            pageRoot.danmakuIndex = i + 1
        }

        pageRoot.lastDanmakuTime = currentTime
    }

    // 二分查找：返回第一条 timestamp >= time 的弹幕索引
    function _findDanmakuIndex(time) {
        var lo = 0
        var hi = pageRoot.danmakuList.count - 1
        var target = pageRoot.danmakuList.count
        while (lo <= hi) {
            var mid = Math.floor((lo + hi) / 2)
            var t = pageRoot.danmakuList.get(mid).timestamp
            if (t < time) {
                lo = mid + 1
            } else {
                target = mid
                hi = mid - 1
            }
        }
        return target
    }

    Component.onCompleted: {
        // [DIAG] 电影/番剧打不开排查：实例创建时的初始参数（WARN 级，用户日志可见）
        console.warn("[DIAG][VideoPlayerPage] onCompleted bvid:", pageRoot.bvid,
                     "isBangumi:", pageRoot.isBangumi, "epId:", pageRoot.epId,
                     "seasonId:", pageRoot.seasonId)
        loadPlayerSettings()
        // 关键修复：主动检查初始 bvid 值并调用 loadData
        // 避免依赖 onBvidChanged/onVisibleChanged 触发，解决时序竞争问题
        if (pageRoot.bvid && pageRoot.bvid !== "") {
            loadData()
        }
    }

    // 加载视频播放器设置（与直播分别保存）
    function loadPlayerSettings() {
        pageRoot.volume = Settings.getReal("video/volume", 1.0)
        pageRoot.danmakuEnabled = Settings.getBool("video/danmaku/enabled", true)
        pageRoot.danmakuSize = Settings.getReal("video/danmaku/size", 1.0)
        pageRoot.danmakuOpacity = Settings.getReal("video/danmaku/opacity", 1.0)
        pageRoot.danmakuRangeIndex = Settings.getInt("video/danmaku/rangeIndex", 3)
        pageRoot.danmakuSpeedIndex = Settings.getInt("video/danmaku/speedIndex", 1)
        pageRoot.danmakuOutlineStyle = Settings.getInt("video/danmaku/outlineStyle", 0)
        pageRoot.playbackSpeed = Settings.getReal("video/playbackSpeed", 1.0)
        pageRoot.danmakuFpsLimit = Settings.getInt("video/danmaku/fpsLimit", 60)
        pageRoot.sponsorEnabled = Settings.getBool("video/sponsor/enabled", true)
        var disabledKeys = Settings.getString("video/sponsor/skipDisabled", "")
        pageRoot.sponsorSkipDisabled = disabledKeys === ""
                ? [] : disabledKeys.split(",")
        pageRoot.miniProgressEnabled = Settings.getBool("video/miniProgress/enabled", true)
        FramePacer.setTargetRate(pageRoot.danmakuFpsLimit)
    }

    function savePlayerSettings() {
        Settings.setReal("video/volume", pageRoot.volume)
        Settings.setBool("video/danmaku/enabled", pageRoot.danmakuEnabled)
        Settings.setReal("video/danmaku/size", pageRoot.danmakuSize)
        Settings.setReal("video/danmaku/opacity", pageRoot.danmakuOpacity)
        Settings.setInt("video/danmaku/rangeIndex", pageRoot.danmakuRangeIndex)
        Settings.setInt("video/danmaku/speedIndex", pageRoot.danmakuSpeedIndex)
        Settings.setInt("video/danmaku/outlineStyle", pageRoot.danmakuOutlineStyle)
        Settings.setReal("video/playbackSpeed", pageRoot.playbackSpeed)
        Settings.setInt("video/danmaku/fpsLimit", pageRoot.danmakuFpsLimit)
        Settings.setBool("video/sponsor/enabled", pageRoot.sponsorEnabled)
        Settings.setString("video/sponsor/skipDisabled",
                           (pageRoot.sponsorSkipDisabled || []).join(","))
        Settings.setBool("video/miniProgress/enabled", pageRoot.miniProgressEnabled)
    }

    // 加载看门狗的重试计数（换视频时清零，最多自动重试一次）
    property int _loadWatchdogFired: 0

    // 音轨在播放途中消失（DASH 音频流断流 / AAC 解码失败）。
    // 视频轨还活着，mpv 不会产生 END_FILE/ERROR，旧实现就只剩画面没声音。
    // 这里复用"播放错误"那条重开路径：从当前位置续播 + 轮换备选 CDN。
    function handleAudioLost() {
        if (pageRoot.wasClosed || pageRoot.bvid === "") return
        if (pageRoot._retryingPlayback) return
        var pos = mpvPlayer.position
        var dur = mpvPlayer.duration
        // 还没起来、或已经播到结尾（正常结束）都不算丢失
        if (pos <= 0 || dur <= 0 || pos >= dur - 5000) return
        // 距离上次音频丢失超过 5 分钟 → 视为新的独立事件，清空连败计数。
        // 否则同一个视频看两小时、网络抖 6 次就会误触上限判定成"彻底失败"
        var now = Date.now()
        if (pageRoot._lastAudioLossAt > 0 && now - pageRoot._lastAudioLossAt > 300000) {
            pageRoot._audioLossRetries = 0
        }
        pageRoot._lastAudioLossAt = now
        if (pageRoot._audioLossRetries >= 5) {
            pageRoot.loadFailed = true
            console.warn("[VideoPlayerPage] audio lost, retry limit reached, giving up")
            return
        }
        pageRoot._audioLossRetries += 1
        // 连续两次都起不来 → 目标 CDN 上很可能确实没有这个音频对象
        // （换成视频的 host 后 404）。关掉"音频跟随视频"，退回各用各的镜像，
        // 下一轮重试就会用回服务端原始 audioUrl / audioBackupUrls
        if (pageRoot._audioLossRetries >= 2) {
            mpvPlayer.audioCdnAlign = false
        }
        pageRoot._savedPositionBeforeRetry = pos
        pageRoot._retryingPlayback = true
        console.warn("[VideoPlayerPage] audio track lost at", pos, "ms, reopening at same position, attempt",
                     pageRoot._audioLossRetries)
        playbackRetryTimer.start()
    }

    // 退出动画开始前调用：立即停止 mpv 渲染，让 QSG 回到 vsync 模式
    // 避免退出动画被 mpv 的 30fps 渲染节奏拖慢
    function stopPlayer() {
        // 关闭播放器时立刻交还电源策略，别让电脑保持"永不熄屏"
        App.setScreenWakeLock(false, "video")
        closePopups()
        savePlayerSettings()
        pageRoot.reportFinalProgress()
        heartbeatTimer.stop()
        mpvPlayer.stop()
        mpvPlayer.source = ""
        mpvPlayer.audioSource = ""
        danmakuTimer.stop()
        pageRoot.danmakuList.clear()
        pageRoot.danmakuIndex = 0
        pageRoot.lastDanmakuTime = 0
        if (videoDanmakuOverlay) videoDanmakuOverlay.clear()
    }

    // 真正的"关闭清理"。由 onVisibleChanged(false) 经 hiddenCleanupTimer
    // 延迟调用，避免可见性抖动把正在加载的播放器杀掉。
    function hiddenCleanup() {
        pageRoot.wasClosed = true
        closePopups()
        pageRoot.reportFinalProgress()
        heartbeatTimer.stop()
        loadWatchdog.stop()
        mpvPlayer.stop()
        mpvPlayer.source = ""
        mpvPlayer.audioSource = ""
        pageRoot.clearData()
        pageRoot.danmakuList.clear()
    }

    // 统一的上报函数，自动判断番剧/普通视频
    // allowZero: 是否允许 progress=0（首次上报时使用）
    function doReportHistory(progress, allowZero) {
        if (!Login.isLoggedIn || pageRoot.aid === "" || pageRoot.cid === "") return
        if (!allowZero && progress <= 0) return
        if (progress < 0) return
        pageRoot._lastReportedProgress = progress
        if (pageRoot.isBangumi && pageRoot.epId && pageRoot.seasonId) {
            InteractionManager.reportBangumiHistory(pageRoot.aid, pageRoot.cid, progress, pageRoot.videoDuration, pageRoot.epId, pageRoot.seasonId)
        } else {
            InteractionManager.reportHistory(pageRoot.aid, pageRoot.cid, progress, pageRoot.videoDuration)
        }
    }

    // 向服务器上报最终播放进度（退出/暂停/切换视频时调用）
    function reportFinalProgress() {
        if (!Login.isLoggedIn || pageRoot.aid === "" || pageRoot.cid === "") return
        if (mpvPlayer.duration <= 0) return
        var progress = Math.floor(mpvPlayer.position / 1000)
        if (progress > 0 && progress !== pageRoot._lastReportedProgress) {
            doReportHistory(progress, false)
        }
    }

    // 窗口尺寸/缩放变化：抽屉若开着，按新尺寸重算宽度与位置
    // 加存在性判断：根对象的 width/height 在子项创建之前就可能变化，
    // 此时 id 还是 undefined，直接取 .opened 会抛引用错误
    onWidthChanged: {
        if (descSheet && descSheet.opened) applyDrawerGeometry()
        else if (settingsSheet && settingsSheet.opened) applyDrawerGeometry()
    }
    onHeightChanged: {
        if (descSheet && descSheet.opened) applyDrawerGeometry()
        else if (settingsSheet && settingsSheet.opened) applyDrawerGeometry()
    }

    onVisibleChanged: {
        if (!visible) {
            // 输入框的 I 型/箭头光标是应用级 override：页面切走时还原，
            // 否则指针会一直停在 I 型（与直播页、搜索页同一套处理）
            App.setTextInputCursor(false)
            App.setUiArrowCursor(false)
            // 小窗模式下页面变为不可见（外部关闭视频的兜底路径）：
            // 退出小窗模式，恢复主窗口几何与常规 UI。播放器随本页子树
            // 由 Loader 统一销毁（不做 reparent——销毁中移动子对象会
            // use-after-free），_restoreFromMini 由 isMiniWindow=false 短路
            if (pageRoot.isMiniWindow) {
                pageRoot.isMiniWindow = false
                App.exitMiniPlayerMode()
                return   // 后续清理由 Component.onDestruction 兜底
            }
            // 进入小窗时 pageStack.visible=false 使本页 visible 从父级"流动"
            // 为 false（Qt 语义：父项 visible 变化直接改变全部子孙的 visible
            // 值并触发 visibleChanged），非真实关闭——播放器随后 reparent 到
            // miniPlayerHost 继续播放，绝不能走下面的关闭清理
            if (App.miniPlayerMode) return
            pageRoot.wasClosed = true
            closePopups()
            // 连接层复位保持同步（代价小、且是 480P 降级的规避手段）；
            // 真正会"杀掉播放器"的清理才延后。
            PlayUrlManager.resetConnectionState()
            // 只有"真的关掉了"才做销毁式清理：延后 600ms，期间若恢复可见
            // （父级 overlay 在跑动画、宿主换层）就取消 —— 否则会把正在加载
            // 的播放器当场杀掉，再可见时只能从头重来。
            hiddenCleanupTimer.restart()
        } else {
            hiddenCleanupTimer.stop()
            // 页面从关闭状态重新可见时，重新拉取数据以保证点赞/点踩/收藏等状态最新
            if (pageRoot.wasClosed && pageRoot.bvid !== "") {
                pageRoot.wasClosed = false
                // 清理已延后（可能还没跑），这里要主动放开 loadData 的占位守卫，
                // 否则 loadingBvid 仍等于 bvid，loadData 会被直接 return 掉 → 永久加载中
                if (mpvPlayer.source === "" && !pageRoot.videoUrlInfo) {
                    pageRoot.loadingBvid = ""
                    pageRoot._loadWatchdogFired = 0
                }
                loadData()
            } else if (pageRoot.bvid !== "" && pageRoot.aid !== "" && mpvPlayer.source === "") {
                // 页面重新可见时，如果已有数据但播放器没有源，重新加载播放
                if (pageRoot.videoUrlInfo) {
                    var info = pageRoot.videoUrlInfo
                    if (info.flvUrl && info.flvUrl !== "") {
                        mpvPlayer.source = info.flvUrl
                        mpvPlayer.audioSource = ""
                    } else if (info.videoUrl && info.videoUrl !== "") {
                        mpvPlayer.source = info.videoUrl
                        mpvPlayer.audioSource = info.audioUrl || ""
                    }
                    mpvPlayer.play()
                    // 重新加载时也重新获取弹幕
                    if (pageRoot.cid !== "" && pageRoot.danmakuList.count === 0) {
                        scheduleDanmakuRequest(pageRoot.cid)
                    }
                } else {
                    loadData()
                }
            }
            // ===== 播放器页面打开时：抢键盘焦点，让 Space/Left/Right/Esc 快捷键能收到 =====
            if (visible) {
                pageRoot.focus = true
                pageRoot.forceActiveFocus()
            }
        }
    }

    // ========== 播放器快捷键 ==========
    //   Space  : 播放 / 暂停
    //   ←      : 快退 5s
    //   →      : 快进 5s
    //   Esc    : 全屏时先退出全屏
    // 生效前提：
    //   1. 页面可见（pageRoot.visible）
    //   2. 当前焦点不在 FluTextBox / TextInput 等可输入控件上（避免打字时空格打断播放）
    //   3. 视频已有 source（mpvPlayer.source !== ""）

    // 判断焦点是否在「可输入控件」上（打字时禁止快捷键打断播放）
    function _isFocusOnInput() {
        var obj = ApplicationWindow.activeFocusItem
        if (!obj) return false
        var name = (obj.objectName || "") + (obj.toString ? obj.toString() : "")
        return name.indexOf("TextBox") >= 0
            || name.indexOf("TextInput") >= 0
            || name.indexOf("TextField") >= 0
            || name.indexOf("LineEdit") >= 0
            || name.indexOf("Search") >= 0
            || name.indexOf("Input") >= 0
    }

    // 封装：播放/暂停切换（与底部播放按钮完全一致，避免两套逻辑漂移）
    function _shortcutTogglePlayPause() {
        closePopups()
        if (mpvPlayer.playing) {
            mpvPlayer.pause()
        } else if (mpvPlayer.source !== "") {
            var duration = mpvPlayer.duration > 0 ? mpvPlayer.duration
                                                  : (pageRoot.videoDuration > 0 ? pageRoot.videoDuration * 1000 : 0)
            if (mpvPlayer.position + 500 >= duration && duration > 0) {
                pageRoot.doSeek(0)
            }
            mpvPlayer.play()
        }
    }

    // 封装：相对 seek ±毫秒，自动 clamp 到 [0, duration]
    function _shortcutSeekRelative(deltaMs) {
        if (!mpvPlayer || mpvPlayer.source === "") return
        var dur = mpvPlayer.duration > 0 ? mpvPlayer.duration
                                        : (pageRoot.videoDuration > 0 ? pageRoot.videoDuration * 1000 : 0)
        var cur = mpvPlayer.position || 0
        var target = cur + deltaMs
        if (dur > 0) target = Math.max(0, Math.min(target, dur))
        else target = Math.max(0, target)
        pageRoot.doSeek(target)
    }

    focus: true
    activeFocusOnTab: false

    // ========== 播放器快捷键（Shortcut：不依赖焦点，窗口级全局匹配，用户点击子控件抢焦点也不影响） ==========
    // Qt Quick Controls 2 Shortcut 的 sequence 支持字符串直接写键名（"Space"、"Left"、"Right"、"Esc" 等），
    // 不用 StandardKey，避免 StandardKey.MoveToNextChar 在某些平台被解释为 "Ctrl+F" 或 "Shift+Right" 等组合键。
    Shortcut {
        sequence: "Space"
        // 只在视频页可见 + 非输入框打字中 + 视频已加载时才生效
        //（小窗模式下页面 visible 从父级"流动"为 false，需用 isMiniWindow 放行）
        enabled: (pageRoot.visible || pageRoot.isMiniWindow) && !pageRoot._isFocusOnInput() && mpvPlayer.source !== ""
        onActivated: {
            _shortcutTogglePlayPause()
        }
    }
    Shortcut {
        sequence: "Left"
        enabled: (pageRoot.visible || pageRoot.isMiniWindow) && !pageRoot._isFocusOnInput() && mpvPlayer.source !== ""
        onActivated: {
            _shortcutSeekRelative(-5000)
        }
    }
    Shortcut {
        sequence: "Right"
        enabled: (pageRoot.visible || pageRoot.isMiniWindow) && !pageRoot._isFocusOnInput() && mpvPlayer.source !== ""
        onActivated: {
            _shortcutSeekRelative(5000)
        }
    }
    Shortcut {
        sequence: "Esc"
        // 全屏退出全屏；小窗模式退出小窗（非全屏非小窗时 Esc 允许交给主窗口关页面）
        enabled: pageRoot.isMiniWindow || (pageRoot.visible && pageRoot.isFullScreen)
        onActivated: {
            if (pageRoot.isMiniWindow)
                pageRoot.exitMiniWindow()
            else
                pageRoot.isFullScreen = false
        }
    }

    // 小窗模式退出监听：非本页发起的退出路径（main.qml 窗口关闭拦截等）
    // 经 App.miniPlayerModeChanged 驱动本页恢复
    Connections {
        target: App
        function onMiniPlayerModeChanged() {
            if (!App.miniPlayerMode)
                pageRoot._restoreFromMini()
        }
    }

    // 视频弹幕发送响应：code=0 成功，非 0 展示错误信息
    Connections {
        target: Api
        function onVideoDanmakuSendResult(data) {
            pageRoot._danmakuSending = false
            _danmakuSendGuard.stop()
            try {
                var dataStr = typeof data === "string" ? data : data.toString()
                var resp = JSON.parse(dataStr)
                if (resp.code === 0) {
                    // 成功后清空输入框；弹幕经服务器入库，重新加载
                    // 视频或刷新页面后可见（不做本地立即上屏，与
                    // danmakuList 的静态加载模型保持一致）
                    danmakuInput.text = ""
                } else {
                    var errMsg = resp.message || ("错误码: " + resp.code)
                    if (resp.code === -101) errMsg = "请先登录后发送弹幕"
                    pageInfoBar.showWarning("发送失败: " + errMsg)
                }
            } catch (e) {
                pageInfoBar.showWarning("发送失败: 响应解析错误")
            }
        }
    }

    Component.onDestruction: {
        // 兜底释放防息屏锁：页面被直接销毁时不一定走 stopPlayer，
        // 漏掉这里会让电脑一直不熄屏（比不防息屏更糟）
        App.setScreenWakeLock(false, "video")
        // 输入框光标 override 的兜底还原（应用级，残留会全局变 I 型/箭头）
        App.setTextInputCursor(false)
        App.setUiArrowCursor(false)
        closePopups()
        // 小窗模式下被销毁（外部代码直接关页面的兜底路径）：退出小窗模式，
        // 恢复主窗口几何与常规 UI。播放器/迷你 UI 层随本页子树一并销毁
        //（miniUiRoot 已随本页 reparent，销毁中不做 reparent——会 use-after-free），
        // Connections 监听此时可能已失效，必须先置标志再退出，_restoreFromMini
        // 由 isMiniWindow=false 短路跳过
        if (pageRoot.isMiniWindow) {
            pageRoot.isMiniWindow = false
            App.exitMiniPlayerMode()
        }
        // 恢复被隐藏的鼠标指针（override cursor 是应用级的，不恢复会全局无指针）
        App.setPlayerCursorHidden(false)
        // 上报最终播放进度
        pageRoot.reportFinalProgress()
        heartbeatTimer.stop()
        // mpv 实例由 C++ 析构函数统一异步终止；此处不再重复 stop/source，
        // 避免在销毁过程中向 mpv 发送命令触发竞争。
    }

    onBvidChanged: {
        // 换视频即清掉"被覆盖暂停"的标记，避免新视频一加载就被上一次的冻结状态影响
        pageRoot._suspendedByHost = false
        // 新视频给一次全新的看门狗额度
        pageRoot._loadWatchdogFired = 0
        loadData()
    }

    // 加载弹幕（带 CID 去重：同 CID 且上次请求未完成时跳过，避免频繁切换时 CPU 峰值造成播放卡顿）
    function requestDanmakuSafe(cid) {
        if (!cid || cid === "") return
        if (pageRoot._danmakuRequesting && pageRoot._lastReqDanmakuCid === cid) {
            return
        }
        // 若 CID 不同但上次请求还在，仍然允许发新请求（切集后弹幕必须重新拉），只是打印一下提示
        if (pageRoot._danmakuRequesting) {
        }
        pageRoot._lastReqDanmakuCid = cid
        pageRoot._danmakuRequesting = true
        videoDanmakuManager.getDanmakuList(cid)
    }

    // 【计划】弹幕请求：等 mpv fileLoaded（首帧解码完成、画面稳定）之后再延迟 1s 发，
    //   让播放器先渲染出画面、history seek 完成，避免弹幕 XML 解析 + 首帧解码同时打在同一时间点造成"画面顿一下"。
    function scheduleDanmakuRequest(cid) {
        if (!cid || cid === "") return
        pageRoot._pendingDanmakuCid = cid
        // 1. 先启动一个默认 1.2s 的兜底计时器（如果 fileLoaded 信号来得更晚，后面会再 restart）
        danmakuDelayTimer.restart()
    }

    function clearData() {
        // 先保存番剧相关状态，稍后恢复
        var savedIsBangumi = pageRoot.isBangumi
        var savedEpId = pageRoot.epId
        var savedSeasonId = pageRoot.seasonId
        var savedSeasonType = pageRoot.seasonType
        var savedBangumiTitle = pageRoot.bangumiTitle
        var savedBangumiCover = pageRoot.bangumiCover
        var savedBangumiTotalCount = pageRoot.bangumiTotalCount
        var savedBangumiIndexFormat = pageRoot.bangumiIndexFormat
        
        // 加载新视频时重置关闭标记，避免 onVisibleChanged 误触发重复加载
        pageRoot.wasClosed = false
        pageRoot.aid = ""
        pageRoot.cid = ""
        pageRoot.mid = ""
        pageRoot.cover = ""
        pageRoot.upFace = ""
        pageRoot.upPendantImage = ""
        pageRoot.upVerify = -1
        pageRoot.upVipType = 0
        pageRoot.upHasCollect = false
        pageRoot.description = ""
        pageRoot.argueMsg = ""
        pageRoot.noReprint = false
        pageRoot.videoUrlInfo = null
        pageRoot.videoDuration = 0
        pageRoot.defaultFavoriteFid = ""
        pageRoot.pendingFavoriteClick = false
        pageRoot.historyReported = false
        pageRoot.lastPlayTime = 0
        pageRoot.lastPlayCid = ""
        // 注意：**不要**在这里重置 _detailCid。loadData 每次（含切集）都会跑，
        // 清掉它会让同一次打开里重复发进度请求，而第二次请求会把第一次刚拿到的
        // _pendingSeek 清成 0（进度就恢复不了）。去重靠 cid 变化即可：
        // 同一集 _detailCid == cid 跳过；切集 cid 变了自然会重新请求。
        // 空降助手状态复位（换视频后旧片段立即失效）
        pageRoot.sponsorSegments = []
        pageRoot._sponsorFetchedKey = ""
        pageRoot._sponsorSkipGuardMs = 0
        // 提交表单里存着上一个视频的起止时间：必须清空，否则会把片段提交到
        // 新视频上（表单在设置抽屉里常驻，不会自己重置）
        if (settingsSheet) settingsSheet.resetSponsorForm()
        pageRoot._historyRestored = false
        pageRoot._lastReportedProgress = -1
        pageRoot._pendingSeek = 0
        // 番剧/影视续播：_pendingSeek 刚被清 0，这里把 season 详情带来的进度
        // （user_status.progress，秒→毫秒）灌回去，交给 fileLoaded 后的
        // pendingSeekTimer 去 seek。普通视频走 _pgcResumeMs == 0，不生效。
        if (pageRoot._pgcResumeMs > 0) {
            pageRoot._pendingSeek = pageRoot._pgcResumeMs
            pageRoot.lastPlayTime = pageRoot._pgcResumeMs
            pageRoot._historyRestored = false
            // 立刻清零：同一个页面实例后续若切到普通视频，不能让这集的进度
            // 又灌给新视频（本集再触发 loadData 时 videoDetailReady 会重新赋）
            pageRoot._pgcResumeMs = 0
        }
        pageRoot.playbackRetryCount = 0
        pageRoot._audioLossRetries = 0
        pageRoot._lastAudioLossAt = 0
        pageRoot._retryingPlayback = false
        pageRoot._savedPositionBeforeRetry = 0
        // 画面看门狗复位（换视频后重新计数，否则沿用上一个视频的冻结计数）
        pageRoot._stallTicks = 0
        pageRoot._stallRecoverCount = 0
        pageRoot._stallLastFrames = -1
        pageRoot._stallLastPos = -1
        // 音频看门狗同样复位
        pageRoot._audioStallTicks = 0
        pageRoot._audioStallLastPos = -1
        pageRoot._audioStallLastPts = -1
        // 字幕状态复位：换视频必须清空字幕轨，否则切到"无字幕"的新视频时，
        // 新视频发出的空列表会被 onSubtitleListReady 的"空列表不覆盖非空"
        // 守卫拦下，导致**残留上一个视频的字幕轨**（选的是别人的字幕）
        pageRoot.subtitleTracks = []
        pageRoot.currentSubtitleIndex = -1
        // 重置番剧相关属性（保留番剧状态用于后续加载）
        pageRoot.isBangumi = savedIsBangumi
        pageRoot.seasonId = savedSeasonId
        pageRoot.epId = savedEpId
        pageRoot.seasonType = savedSeasonType
        pageRoot.bangumiTitle = savedBangumiTitle
        pageRoot.bangumiCover = savedBangumiCover
        pageRoot.bangumiTotalCount = savedBangumiTotalCount
        pageRoot.bangumiIndexFormat = savedBangumiIndexFormat
        pageRoot._bangumiEpisodesLoaded = false
        pageRoot._bangumiFetchingVideoInfo = false
        pageRoot.commentModel.clear()
        pageRoot.recommendModel.clear()
        pageRoot.uploadModel.clear()
        pageRoot.episodesModel.clear()
        pageRoot.pagesModel.clear()
        pageRoot.hasUgcSeason = false
        pageRoot.seasonCurrentIndex = -1
        pageRoot.seasonTitle = ""
        pageRoot.hasPages = false
        pageRoot.pageCurrentIndex = -1
        pageRoot.viewPoints = []
        pageRoot._pendingPageCid = ""
        pageRoot._pendingPageIndex = -1
        pageRoot.commentTotal = 0
        pageRoot.commentPage = 0
        pageRoot.commentLoadingMore = false
        pageRoot.commentLoading = false
        pageRoot.commentHasNextPage = true
        pageRoot.uploadPage = 1
        pageRoot._commentsLoaded = false
        pageRoot._relatedLoaded = false
        pageRoot._relatedRetryBangumi = false
        pageRoot._uploadsLoaded = false
        pageRoot._pendingLoadComments = false
        pageRoot._needLoad = false
        // 弹幕请求去重状态清理
        pageRoot._lastReqDanmakuCid = ""
        pageRoot._danmakuRequesting = false
        // 弹幕延迟请求状态清理：取消尚未发出的弹幕计划请求，避免切视频后旧集弹幕延迟跑出来
        pageRoot._pendingDanmakuCid = ""
        danmakuDelayTimer.stop()
        commentLoadTimer.stop()
        pageRoot.uploadTotalPages = 0
        pageRoot.currentQuality = ""
        pageRoot.currentQualityId = 0
        pageRoot.qualityList = []
        pageRoot.videoTitle = "视频播放"
        pageRoot.upName = "加载中..."
        pageRoot.upFans = ""
        pageRoot.upArchiveCount = 0
        pageRoot.viewCount = "0"
        pageRoot.danmakuCount = "0"
        pageRoot.likeCount = "0"
        pageRoot.coinCount = "0"
        pageRoot.favoriteCount = "0"
        pageRoot.rawLikeCount = 0
        pageRoot.rawCoinCount = 0
        pageRoot.rawFavoriteCount = 0
        pageRoot.shareCount = "0"
        pageRoot.pubDate = ""
        pageRoot.onlineCount = ""
        pageRoot.isLiked = false
        pageRoot.isDisliked = false
        pageRoot.isCoined = false
        pageRoot.coinCountToday = 0
        pageRoot.lastCoinMultiply = 0
        pageRoot.lastCoinSelectLike = 0
        pageRoot.lastDislikeOldLiked = false
        pageRoot.lastDislikeOldDisliked = false
        pageRoot.isFavorited = false
        pageRoot.isFollowing = false
        pageRoot.replyToUser = ""
        pageRoot.replyRpid = ""
        pageRoot.replyRootRpid = ""
        // 清理播放器状态，避免重复打开同一视频时无法重新加载
        mpvPlayer.stop()
        mpvPlayer.source = ""
        mpvPlayer.audioSource = ""
        playbackRetryTimer.stop()
        firstFrameWatchdog.stop()
        pageRoot._firstFrameSeen = false
        // 清理弹幕数据
        danmakuTimer.stop()
        pageRoot.danmakuList.clear()
        pageRoot.danmakuIndex = 0
        pageRoot.lastDanmakuTime = 0
        pageRoot._lastTickTime = -1
        if (videoDanmakuOverlay) videoDanmakuOverlay.clear()
        // 关闭页面后重置控制栏和右侧标签页，下次打开新视频时恢复默认状态
        pageRoot.controlsVisible = false
        pageRoot.cursorHidden = false
        hideControlsTimer.stop()
        hideCursorTimer.stop()
        // ===== 选集/合集列表自动滚动标志重置：每个新打开的番剧/视频首次切换到选集 tab 时重新滚到当前集 =====
        pageRoot._pagesListAutoScrolled = false
        pageRoot._ugcEpisodesAutoScrolled = false
        if (rightStack) rightStack.currentIndex = 0
    }

    Timer {
        id: commentLoadTimer
        interval: 300  // 延迟300ms，等待打开动画完成
        repeat: false
        onTriggered: {
            if (pageRoot._pendingLoadComments && pageRoot._loadingBvid === pageRoot.bvid) {
                pageRoot._pendingLoadComments = false
                loadComments()
                pageRoot._commentsLoaded = true
            }
        }
    }

    Timer {
        id: retryTimer
        interval: 1500
        repeat: false
        onTriggered: {
            if (pageRoot.bvid !== "") {
                // 重试时清理旧数据与播放器状态，再重新请求
                pageRoot.clearData()
                // 检查是否是番剧
                var isBangumi = pageRoot.isBangumi
                var currentBvid = pageRoot.bvid || ""
                var isFakeBvid = currentBvid.indexOf("bangumi_") === 0
                
                if (isBangumi && (isFakeBvid || pageRoot.epId)) {
                    // 番剧专用路径重试
                    loadData()
                } else {
                    // 普通视频重试
                    PlayUrlManager.getVideoUrlByBvid(pageRoot.bvid)
                }
            }
        }
    }

    // 加载看门狗：playurl 请求如果在网络层被静默丢弃（被更新的请求取代、
    // 连接被掐断、回复解析不出东西但没报错），页面会**永久**停在
    // loadingBvid == bvid 的"加载中"状态 —— loadData 后续全被这个守卫拦掉，
    // 表现就是"视频页一直转圈，退出重进才正常"。这里超时后自动重试一次。
    Timer {
        id: loadWatchdog
        interval: 15000
        repeat: false
        onTriggered: {
            if (!pageRoot.visible) return
            if (pageRoot.videoUrlInfo) return
            if (mpvPlayer.source !== "") return
            if (pageRoot.loadingBvid === "") return
            if (pageRoot._loadWatchdogFired >= 1) {
                console.warn("[VideoLoad] 二次超时，停止自动重试 bvid:", pageRoot.bvid)
                pageRoot.loadingBvid = ""
                pageRoot.loadFailed = true
                pageRoot.loadErrorMsg = "加载超时，请重试"
                return
            }
            pageRoot._loadWatchdogFired += 1
            console.warn("[VideoLoad] 15s 未拿到播放地址，自动重试一次 bvid:",
                         pageRoot.bvid, "loadingBvid:", pageRoot.loadingBvid)
            pageRoot.loadingBvid = ""
            pageRoot.loadData()
        }
    }

    // 可见性抖动的宽限清理：父级 overlay 的 opacity 动画、宿主换层都会让
    // 本页瞬时 visible=false。以前这里立刻 stopPlayer + clearData +
    // resetConnectionState，等于把正在加载的播放器当场杀掉，等再次可见只能
    // 从头重来（"多开几次弹窗后视频打不开"就是这么来的）。
    // 改成延后执行：期间恢复可见就取消。
    Timer {
        id: hiddenCleanupTimer
        interval: 600
        repeat: false
        onTriggered: {
            if (pageRoot.visible || pageRoot.isMiniWindow || App.miniPlayerMode) return
            pageRoot.hiddenCleanup()
        }
    }

    // ===== 首帧看门狗：3 秒还不出画面就换下一个 CDN =====
    //
    // 背景：自动档按 华为>腾讯>阿里 挑节点，但某台机器到某家 CDN 的链路可能
    // 就是不通/极慢。mpv 这种情况要么报 loading failed（走 playbackRetryTimer，
    // 但带 2 秒退避、且要等它自己超时），要么干脆一直不出画面（永远不重试）。
    // 这里用"起播 3 秒仍没有 fileLoaded/首帧"统一兜住：直接跳到下一个候选，
    // 不发任何额外探测请求，正常网络下零开销（fileLoaded 一到就 stop）。
    Timer {
        id: firstFrameWatchdog
        interval: 3000
        repeat: false
        onTriggered: {
            if (pageRoot.wasClosed || pageRoot.bvid === "") return
            if (pageRoot._firstFrameSeen) return
            if (mpvPlayer.source === "") return
            if (mpvPlayer.hasVideo || mpvPlayer.playing) return

            // 一个字节都没拿到 → 记为线路坏（中途断开有字节的不算，见 C++ 注释）
            pageRoot.cdnReportResult(pageRoot._cdnHostInUse, false, 0)
            pageRoot._cdnFailoverCount += 1
            console.warn("[CDN] first frame timeout, host:", pageRoot._cdnHostInUse,
                         "failover:", pageRoot._cdnFailoverCount)

            if (pageRoot._cdnFailoverCount >= 3) {
                // 番剧走的是另一套 playurl 参数（epId/seasonId），这里不重复请求，
                // 交给原有的错误重试链路
                if (pageRoot._cdnSignatureRefreshed || pageRoot.isBangumi) {
                    console.warn("[CDN] all candidates failed, stop failover (bangumi:",
                                 pageRoot.isBangumi, ")")
                    return
                }
                // 三个候选都不出画面：大概率不是节点问题，而是这批签名/风控/权限
                // 有问题 → 重新请求 playurl 拿新签名再来一轮（每个视频只做一次）
                pageRoot._cdnSignatureRefreshed = true
                pageRoot._cdnFailoverCount = 0
                pageRoot.playbackRetryCount = 0
                console.warn("[CDN] refresh playurl signatures and retry")
                var q = pageRoot.currentQualityId > 0 ? pageRoot.currentQualityId : Settings.defaultQuality()
                PlayUrlManager.getPlayUrl(pageRoot.aid, pageRoot.cid, q)
                return
            }

            // 复用现有的"换备份 URL 重开"通路，把 2 秒退避压到 150ms
            pageRoot.playbackRetryCount += 1
            pageRoot._retryingPlayback = true
            playbackRetryTimer.interval = 150
            playbackRetryTimer.start()
        }
    }

    // ===== CDN 吞吐打分（P1a，只在自动档生效）=====
    //
    // 每 2 秒采一次实测下载速度（mpv demuxer-cache-state），和本次视频轨码率比：
    //   · 连续 3 个采样都低于「码率 × 1.15」→ 记一次"跑不动"
    //   · 同一 host 累计 2 次 → 软降权 5 分钟（下次挑源排到后面），
    //     但**不打断当前播放**（P1b 才做当场切换）
    // 判据留 1.15 倍余量：刚好跟得上码率也会周期性卡顿，要一点缓冲空间。
    // 采样值 <= 0 表示"未知"（缓存已满、mpv 没给 raw-input-rate），跳过不判。
    Timer {
        id: cdnScoreTimer
        interval: 2000
        repeat: true
        running: pageRoot.isPlaying && pageRoot._firstFrameSeen
                 && pageRoot._videoBandwidth > 0
                 && PlayUrlManager.cdnMode() === 1
        onTriggered: {
            if (!mpvPlayer || !mpvPlayer.hasVideo || mpvPlayer.buffering) return
            var bps = mpvPlayer.sampleDownloadBps()
            if (bps <= 0) return
            pageRoot._cdnLastSampleBps = Math.round(bps)
            var required = pageRoot._videoBandwidth
            if (bps < required * 1.15) {
                pageRoot._cdnSlowSamples += 1
                if (pageRoot._cdnSlowSamples >= 3) {
                    pageRoot._cdnSlowSamples = 0
                    console.warn("[CDN] throughput below bitrate:", pageRoot._cdnLastSampleBps,
                                 "B/s vs required:", required, "host:", pageRoot._cdnHostInUse)
                    pageRoot.cdnReportThroughput(pageRoot._cdnHostInUse, bps, required)
                }
            } else {
                if (pageRoot._cdnSlowSamples > 0)
                    console.warn("[CDN] throughput recovered:", pageRoot._cdnLastSampleBps,
                                 "B/s host:", pageRoot._cdnHostInUse)
                pageRoot._cdnSlowSamples = 0
                // 好样本也上报一次：让 C++ 侧把该 host 的软降权清掉（无历史时直接返回）
                pageRoot.cdnReportThroughput(pageRoot._cdnHostInUse, bps, required)
            }
        }
    }

    Timer {
        id: playbackRetryTimer
        interval: 2000
        repeat: false
        onTriggered: {
            // 首帧看门狗会把间隔临时压到 150ms，这里恢复默认的错误重试退避
            interval = 2000
            pageRoot._retryingPlayback = false
            if (pageRoot.wasClosed || pageRoot.bvid === "") {
                return
            }
            var info = pageRoot.videoUrlInfo
            if (!info) {
                console.warn("[VideoPlayerPage] playback retry: no videoUrlInfo, fallback to reload")
                retryTimer.start()
                return
            }
            mpvPlayer.stop()
            mpvPlayer.source = ""
            mpvPlayer.audioSource = ""
            
            // 尝试使用备选 URL（轮换使用不同的 CDN）
            var videoUrl = info.videoUrl || ""
            var audioUrl = info.audioUrl || ""
            var backupUrls = info.videoBackupUrls || []
            var audioBackupUrls = info.audioBackupUrls || []
            var backupIndex = pageRoot.playbackRetryCount % (backupUrls.length + 1)

            // 用户固定了视频源（设置里选了华为/腾讯/阿里）时**不要**轮换备份：
            // info.videoUrl 已被 C++ 侧换成指定的 host，而 backupUrls 没走
            // handleUrl（还是服务端原始顺序，可能含 cn-sccd/bcache 这类自建
            // 节点）。换备份等于换 CDN，既违背"固定"的语义，也更容易踩到返回
            // 内容不完整的坏节点 —— 2026-10-31 日志里正是轮到 bcache 后
            // FFmpeg 报 partial file 直接 EOF，被判成播完、画面冻住。
            // cdnMode: 0=默认(不干预) 1=自动 2/3/4=固定 → 只有 >=2 才锁死备份
            var fixedCdn = PlayUrlManager.cdnMode() >= 2

            // 断流重连：让新流直接从原位置起播（mpv loadfile 的 start= 选项）。
            // 否则会先把第 0 秒的第一帧解出来、再 seek 回去，用户看到的就是
            // 黑屏/闪跳（日志实证：restart complete @ 0.000000 之后才
            // queuing seek to 763.329）。<=0 时内部忽略，不影响正常起播。
            mpvPlayer.setPendingStart(pageRoot._savedPositionBeforeRetry / 1000.0)

            if (info.flvUrl && info.flvUrl !== "") {
                // FLV 格式：优先使用备选 URL
                var flvBackupUrls = info.flvBackupUrls || []
                if (!fixedCdn && pageRoot.playbackRetryCount > 0 && flvBackupUrls.length > 0) {
                    var flvBackupIndex = (pageRoot.playbackRetryCount - 1) % flvBackupUrls.length
                    mpvPlayer.source = pageRoot.pickCdnCandidate(flvBackupUrls, flvBackupIndex)
                } else {
                    mpvPlayer.source = info.flvUrl
                }
                mpvPlayer.audioSource = ""
            } else if (videoUrl !== "") {
                // DASH 格式：尝试使用备选视频 URL 和音频 URL
                var finalVideoUrl = videoUrl
                var finalAudioUrl = audioUrl
                
                if (!fixedCdn && pageRoot.playbackRetryCount > 0 && backupUrls.length > 0) {
                    finalVideoUrl = pageRoot.pickCdnCandidate(
                                backupUrls, (pageRoot.playbackRetryCount - 1) % backupUrls.length)
                }

                if (!fixedCdn && pageRoot.playbackRetryCount > 0 && audioBackupUrls.length > 0) {
                    finalAudioUrl = pageRoot.pickCdnCandidate(
                                audioBackupUrls, (pageRoot.playbackRetryCount - 1) % audioBackupUrls.length)
                }
                
                mpvPlayer.source = finalVideoUrl
                mpvPlayer.audioSource = finalAudioUrl
            }
            
            // 记录本次实际使用的 CDN host，并启动首帧看门狗：
            // 3 秒还不出画面就判定这条线路不通，直接换下一个候选（不发探测请求）
            pageRoot._cdnHostInUse = pageRoot.urlHostOf(mpvPlayer.source)
            pageRoot._firstFrameSeen = false
            firstFrameWatchdog.restart()

            mpvPlayer.play()
            // 位置已由 loadfile 的 start= 处理，不再额外 seek（否则等于
            // 白白多一次定位，还可能再把画面闪一下）
            pageRoot._pendingSeek = 0
        }
    }

    // ===== 画面卡死看门狗：音频在走、画面不动 =====
    //
    // 症状：播放中突然"声音正常、画面停在最后一帧"，不报错、不退出。
    //
    // 机制（不是猜的，对着 mpv 行为推的）：B站 DASH 的视频流（-30077 等）
    // 与音频流（-30280）是**两条独立的 HTTP 连接、两个 demuxer**。
    // CDN 掐断其中一条时，另一条照跑：
    //   · 掐音频 → 声音消失、画面继续（2026-10-17 已修，去 Cookie 降低风控命中）
    //   · 掐视频 → 视频轨走到 EOF，配合 keep-open 把最后一帧一直挂着；
    //              而 video-sync=audio 让音频继续当主时钟往前跑
    //              => 正是现在这个"音频正常、画面卡住"
    // 两个症状是同一机制的两个方向，所以修法同构：**检测 + 自愈**，而不是合并流。
    //
    // 判定条件（三个同时满足才算卡）：
    //   1. 在播放、有视频轨、不是拖进度后的加载中
    //   2. position 在前进（音频时钟在走，排除"整体缓冲中")
    //   3. renderedFrameCount 连续 3 秒不变（真的没有新画面输出）
    // 处理：换 CDN 备份地址 + 回到原位置重播（复用 playbackRetryTimer 那条链路，
    // 它会轮换 videoBackupUrls/audioBackupUrls）。最多自愈 2 次，避免死循环。
    // 窗口是否最小化/隐藏。看门狗用它排除"不是视频卡了，是窗口压根没在渲染"。
    // 最小化后 QSG 不再触发渲染 → renderedFrameCount 不增长、position 照走，
    // 与"视频流被掐断"在数据上完全同构，只能靠这个外部状态区分
    // （2026-10-31 日志实证：最小化期间 mpv 连刷 "mpv_render_context_render()
    //  not being called or stuck."，随后被误判成画面卡死、白重连了一次）
    readonly property bool _windowNotRendering: {
        var w = Window.window
        if (!w) return false
        return w.visibility === Window.Minimized || w.visibility === Window.Hidden
    }

    Timer {
        id: videoStallWatchdog
        interval: 1000
        repeat: true
        // _windowNotRendering：窗口没在渲染时不做判定（否则最小化 = 必然误判）
        running: pageRoot.visible && mpvPlayer.playing && mpvPlayer.hasVideo
                 && mpvPlayer.duration > 0 && !pageRoot.wasClosed
                 && !pageRoot._windowNotRendering
        // 停过再启（最小化恢复、暂停恢复、加载完成）：旧的位置/帧数记录已过期，
        // 清零重来，否则第一秒就可能拿恢复前的值做差、误判成卡住
        onRunningChanged: {
            if (running) {
                pageRoot._stallTicks = 0
                pageRoot._stallLastFrames = -1
                pageRoot._stallLastPos = -1
            }
        }
        onTriggered: {
            var frames = mpvPlayer.renderedFrameCount()
            var pos = mpvPlayer.position

            var framesMoved = (pageRoot._stallLastFrames >= 0 && frames !== pageRoot._stallLastFrames)
            var posAdvanced = (pageRoot._stallLastPos >= 0 && pos > pageRoot._stallLastPos)

            if (framesMoved || !posAdvanced) {
                // 有画面输出，或时间根本没走（缓冲/刚起播/暂停）—— 不算卡
                pageRoot._stallTicks = 0
            } else {
                pageRoot._stallTicks += 1
            }

            pageRoot._stallLastFrames = frames
            pageRoot._stallLastPos = pos

            if (pageRoot._stallTicks >= 3 && pageRoot._stallRecoverCount < 2
                    && !pageRoot._retryingPlayback) {
                pageRoot._stallRecoverCount += 1
                console.warn("[VideoStall] 画面停住 " + pageRoot._stallTicks + "s（音频仍在走），"
                             + "换 CDN 续播 attempt=" + pageRoot._stallRecoverCount
                             + " pos=" + pos + " frames=" + frames)
                pageRoot._stallTicks = 0
                pageRoot._savedPositionBeforeRetry = pos
                pageRoot.playbackRetryCount += 1
                pageRoot._retryingPlayback = true
                playbackRetryTimer.restart()
            }
        }
    }

    // 进度条拖动防抖。拖动中 onMoved 会连续触发，每像素 seek 一次对
    // DASH 双流（两条 HTTP 连接）等于把 demuxer 反复打断重定位；这里改成
    // 停手 180ms 才发一次，拖动过程只靠滑块位置本身做视觉预览。
    Timer {
        id: seekDebounce
        interval: 180
        repeat: false
        onTriggered: {
            if (mpvPlayer.duration > 0 && pageRoot._seekPendingMs >= 0) {
                pageRoot.doSeek(pageRoot._seekPendingMs)
            }
        }
    }

    // 进度条显示锁定的释放：position 追到目标附近（<1.5s）就立即解锁，
    // 让滑块回到跟随真实位置；迟迟追不上（seek 被网络拖住）则 3 秒后解锁，
    // 避免滑块长时间停在"并未真正到达"的位置上骗人。
    Timer {
        id: seekDisplayRelease
        interval: 100
        repeat: true
        running: pageRoot._seekDisplayMs >= 0
        property int ticks: 0
        onTriggered: {
            ticks += 1
            var reached = Math.abs(mpvPlayer.position - pageRoot._seekDisplayMs) < 1500
            if (reached || ticks > 30) {
                pageRoot._seekDisplayMs = -1
                ticks = 0
            }
        }
    }

    // ===== seek 卡死看门狗：进度条卡住不动、再拖也没反应 =====
    //
    // 症状（2026-10-30 22:39 日志）：连续快进后进度条停住，拖动无响应，
    // 好一点过几十秒自己恢复，否则只能关掉视频重开。
    //
    // 机制：seek 目标超出 demuxer 缓存（日志里 cached range 0 到 319.9s，
    // 而目标是 323.9s 起）时，mpv 必须等 HTTP 读新数据。此刻网络一抖
    // （"Failure when receiving data from the peer"）core 线程就卡在
    // read 里，后续 seek 全部排队（日志里的 queuing seek ... (cascade)），
    // 而且 mpv 不认为自己在 buffering —— QML 侧收不到任何"加载中"信号，
    // 用户看到的就是"死了"。日志里这段空白是 22:39:32 → 22:40:00。
    //
    // 判定：发起 seek 后 15 秒仍未到位（差值 > 3 秒）、在播放、没在重试。
    // 处理：复用 playbackRetryTimer（换 CDN + 从目标位置续播），等价于
    //       用户手动的"关掉重开"，但自动且保留进度。
    Timer {
        id: seekStallWatchdog
        interval: 1000
        repeat: true
        running: pageRoot.visible && !pageRoot.wasClosed && pageRoot._seekRequestedAt > 0
        onTriggered: {
            var elapsed = Date.now() - pageRoot._seekRequestedAt
            var pos = mpvPlayer.position
            if (Math.abs(pos - pageRoot._seekTargetMs) < 3000) {
                // 到位了（或用户已经正常播到目标附近）
                pageRoot._seekRequestedAt = 0
                return
            }
            if (elapsed < 15000) return
            if (pageRoot._retryingPlayback || mpvPlayer.paused) return

            console.warn("[SeekStall] seek 卡住 " + Math.round(elapsed / 1000) + "s 未到位"
                         + " target=" + pageRoot._seekTargetMs + " pos=" + pos
                         + "，换 CDN 从目标位置续播")
            pageRoot._seekRequestedAt = 0
            pageRoot._savedPositionBeforeRetry = pageRoot._seekTargetMs
            pageRoot.playbackRetryCount += 1
            pageRoot._retryingPlayback = true
            playbackRetryTimer.restart()
        }
    }

    // ===== 播放停滞看门狗：没有 seek、看着看着也卡住 =====
    //
    // 覆盖"正常播放中进度条突然不动"的场景（不涉及任何 seek 操作）。
    // 机制与 seek 卡死同源：core 线程阻塞在 demuxer read 上（网络半死连接，
    // 既不返回数据也不结束），time-pos 就不再更新；另一种是缓存耗尽后迟迟
    // 补不回来。两种情况 mpv 都不会自己重连，只能靠外部兜底。
    //
    // 判定：position 连续 N 秒完全不变（正常播放每秒至少走 1）：
    //   · 正在 seek（_seekRequestedAt > 0）→ 交给 seekStallWatchdog，别重复处理
    //   · mpv 明确在缓冲（buffering=true，即 paused-for-cache）→ 容忍 30 秒，
    //     网络慢但还在动弹，过早重连反而更糟
    //   · 没有缓冲标志 → 12 秒即判 core 卡死
    // 处理：换 CDN 从当前位置续播，最多 3 次（避免坏流无限重连）
    Timer {
        id: playbackStallWatchdog
        interval: 1000
        repeat: true
        running: pageRoot.visible && mpvPlayer.playing && mpvPlayer.hasVideo
                 && mpvPlayer.duration > 0 && !pageRoot.wasClosed
        onTriggered: {
            var pos = mpvPlayer.position
            if (pos !== pageRoot._lastPlaybackPos) {
                pageRoot._lastPlaybackPos = pos
                pageRoot._playbackStallTicks = 0
                return
            }
            if (mpvPlayer.paused || pageRoot._retryingPlayback) return
            // seek 进行中由 seekStallWatchdog 负责，这里不插手
            if (pageRoot._seekRequestedAt > 0) return

            pageRoot._playbackStallTicks += 1
            var limit = mpvPlayer.buffering ? 30 : 12
            if (pageRoot._playbackStallTicks < limit) return
            if (pageRoot._playbackStallRecoverCount >= 3) return

            console.warn("[PlaybackStall] 进度停住 " + pageRoot._playbackStallTicks
                         + "s（buffering=" + mpvPlayer.buffering + "）pos=" + pos
                         + "，换 CDN 续播 attempt=" + (pageRoot._playbackStallRecoverCount + 1))
            pageRoot._playbackStallRecoverCount += 1
            pageRoot._playbackStallTicks = 0
            pageRoot._savedPositionBeforeRetry = pos
            pageRoot.playbackRetryCount += 1
            pageRoot._retryingPlayback = true
            playbackRetryTimer.restart()
        }
    }

    // ===== 音频停滞看门狗：画面在走、音频时钟不动 =====
    //
    // 与上面 videoStallWatchdog 完全对称的反方向。CDN 掐断音频流（-30280）
    // 而视频流照跑时，**音轨仍留在 track-list 里（audio-params 不会变 null）**，
    // 所以 C++ 那条 audioLost（音轨消失）收不到 —— 症状就是"画面正常、声音
    // 永久消失"。2026-10-30 的日志实证：20:58~21:05 出现 6 次
    // "Failure when receiving data from the peer, retrying (#N)"，之后缓冲归零，
    // 声音再没回来，用户只能退出重进。
    // 底层还有一层：B 站 m4s 带 Content-Length，连接断在半路时 FFmpeg 常把
    // "提前结束"当 EOF 返回，而原先 stream-lavf-o 没开 reconnect_at_eof，
    // demuxer 就认为这条流正常播完了（已在 mpv 网络选项里补上）。
    //
    // 判定（三个同时满足）：
    //   1. 在播放、有视频轨、时长已知
    //   2. position 在前进（排除整体缓冲/暂停）
    //   3. audioPts 连续 5 秒没有前进（正常 A/V 偏差在 ±50ms 内）
    // 处理：复用 handleAudioLost（自带次数上限 + 恢复原位置），它最终走
    // playbackRetryTimer 轮换 CDN。
    Timer {
        id: audioStallWatchdog
        interval: 1000
        repeat: true
        running: pageRoot.visible && mpvPlayer.playing && mpvPlayer.hasVideo
                 && mpvPlayer.duration > 0 && !pageRoot.wasClosed
        onTriggered: {
            var pos = mpvPlayer.position
            var apts = mpvPlayer.audioPts

            var posAdvanced = (pageRoot._audioStallLastPos >= 0 && pos > pageRoot._audioStallLastPos)
            // 20ms 容差：audioPts 精度到秒的小数，正常播放每秒会走 ~1.0
            var aptsAdvanced = (pageRoot._audioStallLastPts >= 0
                                && apts > pageRoot._audioStallLastPts + 0.02)

            if (!posAdvanced || aptsAdvanced) {
                // 整体没在走（缓冲/暂停/刚起播），或音频时钟正常前进
                pageRoot._audioStallTicks = 0
            } else {
                pageRoot._audioStallTicks += 1
            }

            pageRoot._audioStallLastPos = pos
            pageRoot._audioStallLastPts = apts

            if (pageRoot._audioStallTicks >= 5 && !pageRoot._retryingPlayback) {
                console.warn("[AudioStall] 音频时钟停住 " + pageRoot._audioStallTicks
                             + "s（画面仍在走）pos=" + pos + " apts=" + apts)
                pageRoot._audioStallTicks = 0
                pageRoot.handleAudioLost()
            }
        }
    }

    function requireLogin() {
        if (!Login.isLoggedIn) {
            pageInfoBar.showWarning("请先登录")
            return false
        }
        return true
    }

    // ===== 发送弹幕 =====
    // 发送中防抖；当前弹幕颜色（QML color → 十进制接口参数）
    property bool _danmakuSending: false
    property color danmakuColor: "#FFFFFF"

    function sendVideoDanmaku(text) {
        if (pageRoot._danmakuSending) return
        var msg = (text || "").trim()
        if (msg === "") return
        if (!Login.isLoggedIn) {
            pageInfoBar.showWarning("请先登录后发送弹幕")
            return
        }
        if (pageRoot.cid === "") return
        pageRoot._danmakuSending = true
        // 颜色转十进制（忽略透明度）：R*65536 + G*256 + B
        var colorDecimal = Math.round(pageRoot.danmakuColor.r * 255) * 65536
                        + Math.round(pageRoot.danmakuColor.g * 255) * 256
                        + Math.round(pageRoot.danmakuColor.b * 255)
        // 弹幕落点：当前播放进度。progress 参数单位为毫秒
        //（mpvPlayer.position 本身即毫秒，直接使用；传秒会被记到
        //  秒/1000 处即 00:00 附近）
        var progress = Math.max(0, mpvPlayer.position)
        Api.sendVideoDanmaku(pageRoot.cid, pageRoot.bvid, msg, colorDecimal, progress)
        _danmakuSendGuard.restart()
    }

    Timer {
        id: _danmakuSendGuard
        interval: 1500
        onTriggered: pageRoot._danmakuSending = false
    }

    function loadData() {
        // [DIAG] 电影/番剧打不开排查：入口状态快照（WARN 级，用户日志可见）
        console.warn("[DIAG][loadData] enter bvid:", pageRoot.bvid,
                     "isBangumi:", pageRoot.isBangumi,
                     "epId:", pageRoot.epId, "seasonId:", pageRoot.seasonId,
                     "cid:", pageRoot.cid, "loadingBvid:", pageRoot.loadingBvid,
                     "visible:", pageRoot.visible)
        
        // 番剧加载 - 统一走番剧API路径（支持只有 seasonId 没有 epId 的情况，如推荐卡片）
        if (pageRoot.isBangumi && (pageRoot.epId || pageRoot.seasonId)) {
            var bangumiKey = pageRoot.epId ? ("bangumi_" + pageRoot.epId) : ("bangumi_s" + pageRoot.seasonId)
            var isFakeBvid = (pageRoot.bvid || "").indexOf("bangumi_") === 0
            
            // 如果已有真实bvid且有cid，说明已经加载过番剧详情，直接加载播放URL
            // 也允许"假bvid + cid + epId 已就绪"进入：部分电影 season 接口不返回 bvid，
            // 此时 bvid 仍是假 bvid，但 cid/epId 已从 season 详情拿到，可直接走 PGC 播放
            if (pageRoot.cid && ((!isFakeBvid && pageRoot.bvid) || (isFakeBvid && pageRoot.epId))) {
                // 防止重复加载：检查 loadingBvid 是否已经是当前 bvid
                if (pageRoot.loadingBvid === pageRoot.bvid) {
                    return
                }
                // ===== 先保存属性，再 clearData() =====
                // 注意：commentLoadTimer.start()、scheduleDanmakuRequest()、_loadingBvid/loadingBvid 的设置
                // 必须放在 clearData() 之后！因为 clearData() 内部会 commentLoadTimer.stop() + danmakuDelayTimer.stop()，
                // 放前面会导致刚启动的 timer 被 clearData() 立即 stop，评论 / 弹幕永远不加载！
                var savedBangumiEpId = pageRoot.epId
                var savedBangumiSeasonId = pageRoot.seasonId
                var savedBangumiSeasonType = pageRoot.seasonType
                var savedBvid = pageRoot.bvid
                var savedCid = pageRoot.cid
                var savedAid = pageRoot.aid
                var savedBangumiTitle = pageRoot.bangumiTitle
                var savedBangumiCover = pageRoot.bangumiCover
                
                // ===== 先 clearData() =====
                clearData()
                
                // ===== clearData() 之后再：设置 loading 标记 + 启动 timer =====
                pageRoot.loadingBvid = savedBvid
                pageRoot._loadingBvid = savedBvid
                loadWatchdog.restart()
                pageRoot.loadRetryCount = 0
                pageRoot.loadErrorMsg = ""
                pageRoot.loadFailed = false
                pageRoot.playbackRetryCount = 0
                pageRoot._retryingPlayback = false
                retryTimer.stop()
                playbackRetryTimer.stop()
                pageRoot._commentsLoaded = false
                pageRoot._pendingLoadComments = true
                commentLoadTimer.start()
                scheduleDanmakuRequest(savedCid)
                
                // 恢复所有属性
                pageRoot.isBangumi = true
                pageRoot.epId = savedBangumiEpId
                pageRoot.seasonId = savedBangumiSeasonId
                pageRoot.seasonType = savedBangumiSeasonType
                pageRoot.bvid = savedBvid
                pageRoot.cid = savedCid
                pageRoot.aid = savedAid
                pageRoot.bangumiTitle = savedBangumiTitle
                pageRoot.bangumiCover = savedBangumiCover
                pageRoot.cover = savedBangumiCover
                pageRoot.videoTitle = savedBangumiTitle
                pageRoot._relatedLoaded = false
                pageRoot._uploadsLoaded = false
                
                // 加载播放URL和视频详情
                var bangumiInitQuality = pageRoot.currentQualityId > 0 ? pageRoot.currentQualityId : Settings.defaultQuality()
                // ====== 番剧播放 API 选择策略（本次修复关键，第 3 版） ======
                //  背景：
                //   - 普通 UGC /x/player/wbi/playurl：对 PGC 番剧（如仙王的日常生活 第二季、凡人修仙传 new_ep=null 等）
                //     经常返回 "啥都没有"（playurl 空），必须用 PGC 专用接口
                //   - PGC 专用 /pgc/player/web/playurl：由 PlayUrlManager.getSeasonPlayUrl 实现，同样 WBI 签名 + 带 SESSDATA，
                //     之前注释里的"只能返回 480P（mid=0）"问题在新版代码里已经解决（mid 已正确从 cookie 里拿）
                //  因此：**对 epId 非空的番剧（99%+）默认直接走 PGC playurl**，省掉一轮 normal API 失败 + 回退等待；
                //        只有 epId 空（极少见的 UGC/影视类型 4 走普通接口场景）才 fallback 到 PlayUrlManager.getPlayUrl(normal)
                var forcePgc = !!pageRoot.__forcePgcPlayUrl
                var hasValidEp = (savedBangumiEpId !== undefined && savedBangumiEpId !== null && String(savedBangumiEpId).trim() !== "")
                if (!forcePgc && hasValidEp) forcePgc = true
                if (forcePgc) {
                    pageRoot.__forcePgcPlayUrl = false
                    // 初始加载 → forceMaxQuality=true：Only-FLV 单文件路径必须用 qn=120 才能拿到最高档，
                    // 传 qn=80/64 会被服务器当成"精确匹配"，encode 不存在就静默降级 480P（见 log41）
                    PlayUrlManager.getSeasonPlayUrl(savedCid || "", bangumiInitQuality,
                                                    savedBangumiEpId || "",
                                                    savedBangumiSeasonType || 1,
                                                    savedBvid || "", savedAid || "",
                                                    true /* forceMaxQuality */,
                                                    savedBangumiSeasonId || "")
                } else {
                    PlayUrlManager.getPlayUrl(savedAid, savedCid, bangumiInitQuality)
                }
                pageRoot._bangumiFetchingVideoInfo = true
                PlayUrlManager.getVideoUrlByBvid(savedBvid, savedCid, true)
                
                // 加载剧集列表 - 使用保存的cid避免竞态条件
                if (savedBangumiSeasonId) {
                    PlayUrlManager.getSeasonEpisodes(savedBangumiSeasonId, savedCid)
                }
                return
            }
            
            // 使用假bvid（bangumi_前缀）的首次加载
            if (pageRoot.loadingBvid === bangumiKey) {
                return
            }
            pageRoot.loadingBvid = bangumiKey
            loadWatchdog.restart()
            pageRoot.loadRetryCount = 0
            pageRoot.loadErrorMsg = ""
            pageRoot.loadFailed = false
            pageRoot.playbackRetryCount = 0
            pageRoot._retryingPlayback = false
            retryTimer.stop()
            playbackRetryTimer.stop()
            
            // 保存番剧属性
            var savedBangumiEpId = pageRoot.epId
            var savedBangumiSeasonId = pageRoot.seasonId
            var savedBangumiSeasonType = pageRoot.seasonType
            var savedPendingPageCid = pageRoot._pendingPageCid
            var savedPendingPageIndex = pageRoot._pendingPageIndex
            
            clearData()
            
            // 恢复番剧属性
            pageRoot.isBangumi = true
            pageRoot.epId = savedBangumiEpId
            pageRoot.seasonId = savedBangumiSeasonId
            pageRoot.seasonType = savedBangumiSeasonType
            pageRoot._pendingPageCid = savedPendingPageCid
            pageRoot._pendingPageIndex = savedPendingPageIndex
            
            // 调用番剧API获取详情：有 epId 用 epId，没有 epId（推荐卡片只有 seasonId）用 seasonId
            if (pageRoot.epId && pageRoot.epId !== "") {
                PlayUrlManager.getBangumiByEpId(pageRoot.epId)
            } else if (pageRoot.seasonId && pageRoot.seasonId !== "") {
                PlayUrlManager.getBangumiBySeasonId(pageRoot.seasonId)
            } else {
            }
            return
        }
        
        // 普通视频加载
        if (!pageRoot.bvid || pageRoot.bvid === "") return
        if (pageRoot.loadingBvid === pageRoot.bvid) {
            return
        }
        pageRoot.loadingBvid = pageRoot.bvid
        loadWatchdog.restart()
        pageRoot.loadRetryCount = 0
        pageRoot.loadErrorMsg = ""
        pageRoot.loadFailed = false
        pageRoot.playbackRetryCount = 0
        pageRoot._retryingPlayback = false
        retryTimer.stop()
        playbackRetryTimer.stop()
        
        // 保存 pending 分P值
        var savedPendingPageCid = pageRoot._pendingPageCid
        var savedPendingPageIndex = pageRoot._pendingPageIndex
        
        clearData()
        
        // 恢复 pending 分P值
        pageRoot._pendingPageCid = savedPendingPageCid
        pageRoot._pendingPageIndex = savedPendingPageIndex
        PlayUrlManager.getVideoUrlByBvid(pageRoot.bvid, savedPendingPageCid)
    }

    function loadComments() {
        if (!pageRoot.aid || pageRoot.aid === "") return
        pageRoot.commentModel.clear()
        pageRoot.commentPage = 1
        pageRoot.commentTotal = 0
        pageRoot.commentLoadingMore = false
        pageRoot.commentLoading = true
        pageRoot.commentHasNextPage = true
        var sort = pageRoot.commentSortByHeat ? 2 : 1
        CommentManager.getComments(pageRoot.aid, 1, 1, 20, sort)
    }

    function loadCommentsPage(page, count) {
        if (!pageRoot.aid || pageRoot.aid === "") return
        if (pageRoot.commentLoadingMore) return
        if (page < 1) page = 1
        pageRoot.commentPage = page
        pageRoot.commentLoadingMore = true
        pageRoot.commentLoading = true
        var sort = pageRoot.commentSortByHeat ? 2 : 1
        CommentManager.getComments(pageRoot.aid, 1, page, count || 20, sort)
    }

    function loadRelated() {
        if (!pageRoot.aid || pageRoot.aid === "") return
        pageRoot.recommendModel.clear()
        if (pageRoot.isBangumi && pageRoot.seasonId) {
            PlayUrlManager.getBangumiRecommendations(pageRoot.seasonId)
        } else {
            PlayUrlManager.getRelatedVideos(pageRoot.aid)
        }
    }

    function loadUploads() {
        if (!pageRoot.mid || pageRoot.mid === "") return
        pageRoot.uploadModel.clear()
        pageRoot.uploadPage = 1
        pageRoot.uploadTotalPages = 0
        PlayUrlManager.getUserUploadedVideos(pageRoot.mid, 1, 20)
    }

    function loadUploadsPage(page, count) {
        if (!pageRoot.mid || pageRoot.mid === "") return
        if (page < 1) page = 1
        pageRoot.uploadPage = page
        PlayUrlManager.getUserUploadedVideos(pageRoot.mid, page, count || 20)
    }

    function pad2(n) {
        return n < 10 ? "0" + n : String(n)
    }

    function formatNumber(num) {
        var n = parseInt(num, 10) || 0
        if (n >= 100000000) return (n / 100000000).toFixed(1) + "亿"
        if (n >= 10000) return (n / 10000).toFixed(1) + "万"
        return String(n)
    }

    function formatDuration(seconds) {
        var s = parseInt(seconds, 10) || 0
        var h = Math.floor(s / 3600)
        var m = Math.floor((s % 3600) / 60)
        var sec = s % 60
        if (h > 0) {
            return pad2(h) + ":" + pad2(m) + ":" + pad2(sec)
        }
        return pad2(m) + ":" + pad2(sec)
    }

    // ===== 分段章节辅助 =====
    // 当前播放位置命中的章节索引（-1 = 无章节/未命中）
    readonly property int currentChapterIndex: {
        if (viewPoints.length === 0) return -1
        var pos = mpvPlayer.position / 1000
        for (var i = viewPoints.length - 1; i >= 0; i--) {
            if (pos >= viewPoints[i].from) return i
        }
        return 0
    }
    // 章节标题（含序号前缀），超长截断防溢出播放器区域：
    // 按播放器宽估算可容纳字符数（中文按 1 字符约 14px，"当前章节："前缀
    // + 菜单箭头/内边距预留 120px）
    function chapterTitleAt(idx) {
        if (idx < 0 || idx >= viewPoints.length) return "章节"
        var t = (idx + 1) + " · " + viewPoints[idx].title
        var maxChars = Math.max(6, Math.floor((videoContainer.width - 120) / 14))
        if (t.length > maxChars) t = t.substring(0, maxChars - 1) + "…"
        return t
    }

    // ===== 空降助手辅助 =====
    // 片段类别中文名（悬浮气泡/跳过提示用）
    function sponsorCategoryName(cat) {
        switch (cat) {
        case "sponsor": return "恰饭"
        case "selfpromo": return "自我推广"
        case "intro": return "片头"
        case "outro": return "片尾"
        case "interaction": return "互动提醒"
        case "preview": return "预告"
        case "poi_highlight": return "高能点"
        case "filler": return "无意义内容"
        // 以下 4 类原先缺失（服务器已会下发，只是显示成原始 key）
        case "exclusive_access": return "品牌合作"
        case "padding": return "黑屏填充"
        case "music_offtopic": return "非音乐部分"
        case "jumpscare": return "惊吓"
        default: return cat
        }
    }
    // 片段类别色（进度条色带用；未知类别灰）
    function sponsorCategoryColor(cat) {
        switch (cat) {
        case "sponsor": return "#FFC107"
        case "selfpromo": return "#29B6F6"
        case "intro": return "#AB47BC"
        case "outro": return "#7E57C2"
        case "interaction": return "#66BB6A"
        case "preview": return "#8D6E63"
        case "poi_highlight": return "#EF5350"
        // 新增 4 类用官方色（与浏览器扩展一致）
        case "exclusive_access": return "#008a5c"
        case "padding": return "#222222"
        case "music_offtopic": return "#ff9900"
        case "jumpscare": return "#e53935"
        default: return "#90A4AE"
        }
    }
    // 找出与 [startSec, endSec] 重叠超过 1 秒的已知空降片段（没有则 null）。
    // 用于提交前的本地提示：这个视频多半已经有别人标过同一段了
    function sponsorOverlapOf(startSec, endSec) {
        var list = pageRoot.sponsorSegments || []
        for (var i = 0; i < list.length; ++i) {
            var g = list[i]
            if (!g) continue
            var ov = Math.min(endSec, g.end) - Math.max(startSec, g.start)
            if (ov >= 1) return g
        }
        return null
    }

    // 该类别是否参与自动跳过（设置面板里的勾选状态）
    function sponsorCategorySkippable(cat) {
        return (pageRoot.sponsorSkipDisabled || []).indexOf(cat) < 0
    }

    // 顶部「跳过类型」菜单里勾选/取消某个类别，立即生效并持久化
    function toggleSponsorSkipCategory(cat) {
        var list = (pageRoot.sponsorSkipDisabled || []).slice()
        var i = list.indexOf(cat)
        if (i >= 0) list.splice(i, 1)
        else list.push(cat)
        pageRoot.sponsorSkipDisabled = list
        savePlayerSettings()
    }

    // 提交成功的片段并入本地色带。
    // ★ 只收 actionType === "skip"：sponsorSegments 的隐式不变量就是"只装跳过
    // 片段"，混进 mute/poi 会被 onPositionChanged 当跳过直接 seek。
    // 返回实际新增的条数（覆盖同起点同分类视为替换，不计数）。
    function mergeSponsorSegments(newSegs) {
        if (!newSegs || newSegs.length === 0) return 0
        var list = (pageRoot.sponsorSegments || []).slice()
        var added = 0
        for (var i = 0; i < newSegs.length; ++i) {
            var n = newSegs[i]
            if (!n || (n.actionType && n.actionType !== "skip")) continue
            var replaced = false
            for (var j = 0; j < list.length; ++j) {
                if (list[j].category === n.category
                        && Math.abs(list[j].start - n.start) < 0.5) {
                    list[j] = n
                    replaced = true
                    break
                }
            }
            if (!replaced) {
                list.push(n)
                added++
            }
        }
        // 必须按 start 重排：跳过逻辑假定升序；且必须整体赋值才会触发色带重绘
        list.sort(function(a, b) { return a.start - b.start })
        pageRoot.sponsorSegments = list
        return added
    }
    // 跳过提示：视频区顶部短暂浮现"已跳过 恰饭 1:30-2:30"
    function showSponsorSkip(seg) {
        sponsorSkipBar.skipText = qsTr("已跳过 ") + sponsorCategoryName(seg.category) + " "
                + formatDuration(Math.floor(seg.start)) + "-" + formatDuration(Math.floor(seg.end))
        sponsorSkipBar.visible = true
        sponsorSkipHideTimer.restart()
    }

    function formatTimeAgo(timestamp) {
        var now = Date.now() / 1000
        var diff = now - (parseInt(timestamp, 10) || 0)
        if (diff < 60) return "刚刚"
        if (diff < 3600) return Math.floor(diff / 60) + "分钟前"
        if (diff < 86400) return Math.floor(diff / 3600) + "小时前"
        if (diff < 2592000) return Math.floor(diff / 86400) + "天前"
        if (diff < 31536000) return Math.floor(diff / 2592000) + "个月前"
        return Math.floor(diff / 31536000) + "年前"
    }
    
    // 切换到指定分集
    function switchEpisode(aid, cid, bvid) {
        
        // 获取分集标题
        var newTitle = ""
        for (var i = 0; i < episodesModel.count; i++) {
            var ep = episodesModel.get(i)
            if (ep.cid === cid) {
                seasonCurrentIndex = i
                newTitle = ep.title || ep.part || ""
                break
            }
        }
        
        // 如果没有标题，使用当前视频标题或默认标题
        if (!newTitle || newTitle === "") {
            newTitle = pageRoot.videoTitle || "视频播放"
        }
        
        // 如果是同一视频的不同分P，直接在当前页面切换
        if (pageRoot.bvid === bvid) {
            // 设置 pendingPageCid，loadData 会将其作为 overrideCid 传递给 getVideoUrlByBvid
            pageRoot._pendingPageCid = cid
            pageRoot._pendingPageIndex = seasonCurrentIndex
            
            // 更新视频信息
            pageRoot.aid = aid
            pageRoot.cid = cid
            pageRoot.videoTitle = newTitle
            
            // 立即清理旧弹幕，防止切换期间残留
            danmakuTimer.stop()
            pageRoot.danmakuList.clear()
            pageRoot.danmakuIndex = 0
            pageRoot.lastDanmakuTime = 0
            if (videoDanmakuOverlay) videoDanmakuOverlay.clear()
            
            // 强制重新加载视频（即使 bvid 相同，也需要加载新的 cid）
            pageRoot.loadingBvid = ""  // 重置加载状态，确保 loadData 会重新加载
            loadData()
        } else {
            // 不同视频，立即清理旧弹幕再打开新页面
            danmakuTimer.stop()
            pageRoot.danmakuList.clear()
            pageRoot.danmakuIndex = 0
            pageRoot.lastDanmakuTime = 0
            if (videoDanmakuOverlay) videoDanmakuOverlay.clear()
            if (mpvPlayer) mpvPlayer.stop()
            App.openVideo(bvid, newTitle)
        }
    }
    
    // 切换到指定分P（与switchEpisode统一逻辑）
    function switchPage(cid, pageIdx) {
        
        // 如果是同一分P，跳过
        if (pageRoot.cid === cid) return
        
        // 获取分P/选集信息
        var newTitle = ""
        var newEpId = ""
        var newEpAid = ""
        var newEpBvid = ""
        for (var i = 0; i < pagesModel.count; i++) {
            var pg = pagesModel.get(i)
            if (pg.cid === cid) {
                pageRoot.pageCurrentIndex = i
                newTitle = pg.part || ("P" + pg.page)
                newEpId = pg.epId || ""
                newEpAid = pg.aid || ""
                newEpBvid = pg.bvid || ""
                break
            }
        }
        
        // 如果没有标题，使用当前视频标题或默认标题
        if (!newTitle || newTitle === "") {
            newTitle = pageRoot.videoTitle || "视频播放"
        }
        
        // 更新视频信息
        pageRoot.cid = cid
        // 番剧切集时不更新标题（保持番剧名称，不用分集标题覆盖）
        if (!pageRoot.isBangumi) {
            pageRoot.videoTitle = newTitle
        }
        
        // 番剧：更新epId
        if (pageRoot.isBangumi && newEpId) {
            pageRoot.epId = newEpId
        }
        
        // 立即清理旧弹幕，防止切换期间残留
        danmakuTimer.stop()
        pageRoot.danmakuList.clear()
        pageRoot.danmakuIndex = 0
        pageRoot.lastDanmakuTime = 0
        if (videoDanmakuOverlay) videoDanmakuOverlay.clear()
        
        // 番剧模式：切集 → 使用 PGC getSeasonPlayUrl（普通 UGC /x/player/wbi/playurl 对番剧经常返回「啥都没有」）
        if (pageRoot.isBangumi) {
            var epIdForSwitch = (newEpId && String(newEpId).trim() !== "") ? String(newEpId) : pageRoot.epId
            var switchQuality = pageRoot.currentQualityId > 0 ? pageRoot.currentQualityId : Settings.defaultQuality()
            // 切集 = 自动场景 → forceMaxQuality=true（qn=120），理由同初始加载（Only-FLV 下 qn=80 会降级）
            // 使用每集自己的 aid/bvid（策略C UGC WBI 需要正确的 aid+cid 才能查到播放流）
            PlayUrlManager.getSeasonPlayUrl(cid, switchQuality,
                                            epIdForSwitch, pageRoot.seasonType || 1,
                                            newEpBvid || pageRoot.bvid || "", newEpAid || pageRoot.aid || "",
                                            true /* forceMaxQuality */,
                                            pageRoot.seasonId || "")
            // 同时要把 currentQualityId / __forcePgcPlayUrl 重置好，避免后续逻辑再绕去普通接口
            pageRoot.__bangumiLoopKey = ""
            pageRoot.__bangumiPlayLoopCount = 0
            pageRoot.__forcePgcPlayUrl = false
            // 重新加载弹幕（切集 CID 不同，但如果上一次请求还在跑则跳过重复请求）
            scheduleDanmakuRequest(cid)
            return
        }
        
        // 普通视频模式
        // 强制重新加载视频（即使 bvid 相同，也需要加载新的 cid）
        pageRoot._pendingPageCid = cid
        pageRoot._pendingPageIndex = pageIdx
        pageRoot.loadingBvid = ""  // 重置加载状态，确保 loadData 会重新加载
        loadData()
    }

    // ===== 互动视频 =====
    //
    // 数据链路：view 的 rights.is_stein_gate → playurl 的 interaction.graph_version
    //          → /x/stein/edgeinfo_v2 拿 choices → 选项带 cid 直接切片段
    // 每个分支片段本身就是一个普通分P，所以切片段 = 换 cid 重新取流，
    // 和切分P同一条路，只是不重载简介/评论。

    // 进入新图谱时拉起点节点；同一视频切片段（graphVersion 不变）不重复拉。
    // 切到普通视频（空串）时同样走这里，把旧互动状态清干净
    function syncSteinGraph(graphVersion) {
        var gv = graphVersion || ""
        if (pageRoot.steinGraphVersion === gv) return
        pageRoot.steinGraphVersion = gv
        pageRoot.steinQuestions = []
        pageRoot.steinCurrentChoices = []
        pageRoot.steinOptionsVisible = false
        pageRoot._steinSegmentEnded = false
        pageRoot._steinSegmentEnteredAt = 0
        pageRoot._steinLastPos = -1
        pageRoot._steinStallTicks = 0
        if (gv === "") return
        PlayUrlManager.getSteinEdgeInfo(pageRoot.bvid, gv, 0)
    }

    // 互动视频的图谱版本要问 player 接口（playurl 不下发 interaction），
    // 只在 is_stein_gate 为真、还没拿到版本、且没有正在请求时才发一次
    function maybeFetchSteinGraph() {
        if (!pageRoot.isSteinGate) return
        if (pageRoot.steinGraphVersion !== "") return
        if (pageRoot._steinGraphFetching) return
        if (pageRoot.bvid === "" || pageRoot.cid === "") return
        pageRoot._steinGraphFetching = true
        PlayUrlManager.getSteinGraphVersion(pageRoot.bvid, pageRoot.cid)
    }

    // 按题目的 start_time_r（帧号）算出该弹题的毫秒位置。
    // 官方实测是**整段播完**才给选项，不看 start_time_r，所以这里不计算位置，
    // 只保留 pause_video 语义：接口说不暂停时，选项浮在画面上继续播。
    // （保留函数是为了以后遇到"边播边问"的互动视频时能快速接回来）
    function steinPauseOnShowOf(question) {
        return !(question && question.pauseVideo === false)
    }

    // 过场边（接口 type=0）：没有选项、官方不弹卡片直接续播下一段。
    //
    // **判断绝不能看"选项数量"或 is_default / 文案**：过场边是"单选项 +
    // is_default=1 + option 只有占位 'A '"，但收敛结构里"分支只剩最后一个
    // 真实选项"的问句长得一模一样（实测 BV1S7aZ6ZEGJ 的 'A 娜妃'），官方
    // 照样弹出来让人点。唯一可靠的区分是 type：
    //   type=1 → 有选项的问句（start_time_r 有值、pause_video=1）
    //   type=0 → 过场边（无 start_time_r、pause_video=0）
    function steinIsAutoAdvance(question) {
        if (!question || !question.choices || question.choices.length <= 0) return false
        if (question.type === 1) return false
        if (question.type === 0) return true
        // 老图谱没下发 type：退化为"单选项 + 接口说不暂停"
        return question.choices.length === 1 && question.pauseVideo === false
    }

    // 判定"本片段播完"：置位 + 弹题（题目还没到就等 onSteinEdgeInfoReady 补弹）。
    // 结尾检测有两个来源（计时器看到位置到末尾 / 真 EOF），统一走这里
    function markSteinSegmentEnded() {
        if (pageRoot._steinSegmentEnded) return
        pageRoot._steinSegmentEnded = true
        pageRoot._steinStallTicks = 0
        pageRoot.showSteinQuestion()
    }

    // 弹出一个问题：队列里有就停住等用户选。
    // **只有本片段真的播完才允许弹**（_steinSegmentEnded）。这条是硬约束：
    // 分支片段之间是"回到上一个分支、已看过的选项消失"的收敛结构，切段后
    // 新片段自带的题目会立刻到达；一旦提前弹出来，用户就会看到"选完又被问一遍"
    function showSteinQuestion() {
        if (!pageRoot._steinSegmentEnded) return
        if (pageRoot.steinOptionsVisible) return
        if (pageRoot.steinQuestions.length <= 0) return
        var next = pageRoot.steinQuestions[0]
        pageRoot.steinQuestions = pageRoot.steinQuestions.slice(1)

        // 自动跳转节点：不弹卡片，直接切到目标片段并拉下一个节点
        if (steinIsAutoAdvance(next)) {
            var auto = next.choices[0]
            console.warn("[Stein] auto advance to cid:", auto.cid)
            PlayUrlManager.getSteinEdgeInfo(pageRoot.bvid, pageRoot.steinGraphVersion, auto.id)
            pageRoot.playSteinSegment(auto.cid)
            return
        }

        // 停在最后一帧等选择（libmpv 已设 keep-open=yes，EOF 后画面不会黑）；
        // 接口 pause_video=0 的题不暂停，选项浮在画面上、视频继续播
        if (steinPauseOnShowOf(next) && mpvPlayer) mpvPlayer.pause()
        pageRoot.steinCurrentChoices = (next && next.choices) ? next.choices : []
        pageRoot.steinOptionsVisible = pageRoot.steinCurrentChoices.length > 0
        // WARN 级：日志只记 WARN 及以上，这条用来确认"到底弹了没有"
        console.warn("[Stein] show question, choices:", pageRoot.steinCurrentChoices.length,
                     "remaining:", pageRoot.steinQuestions.length)
    }

    // 选中一个选项：直接切到该选项指向的片段。
    // **不在这里就地消费 steinQuestions**：收敛结构（分支片段播完回到上一个
    // 分支、已看过的选项减少一个）的那组题目属于**新片段**，必须等新片段
    // 播完再弹。finish 后顺序是：切流 → 新片段播完 → 弹剩余的选项
    function selectSteinChoice(choice) {
        if (!choice || !choice.cid) return
        pageRoot.steinOptionsVisible = false
        pageRoot.steinCurrentChoices = []
        // 带本次选中的 edge_id 去问下一个节点的题目（接口会据此返回
        // "回到分支后剩余的选项"，已选过的那个自然消失）
        PlayUrlManager.getSteinEdgeInfo(pageRoot.bvid, pageRoot.steinGraphVersion, choice.id)
        pageRoot.playSteinSegment(choice.cid)
    }

    // 切到互动片段：只换流，不重载简介/评论/UP 信息。
    // 与 switchPage 的差别就在这里——switchPage 走 loadData() 会把整页重来一遍
    function playSteinSegment(cid) {
        if (!cid) return
        // 清掉上一段的所有互动状态：选项面板、题目队列、结尾标记。
        // 题目队列必须清，否则上一段剩下的题目会被当成新片段的题目提前弹出
        pageRoot.steinOptionsVisible = false
        pageRoot.steinCurrentChoices = []
        pageRoot.steinQuestions = []
        pageRoot._steinSegmentEnded = false
        pageRoot._steinSegmentEnteredAt = Date.now()
        pageRoot._steinLastPos = -1
        pageRoot._steinStallTicks = 0
        // 换片段 = 换一次加载，CDN 逃生计数重新起算
        pageRoot._cdnFailoverCount = 0
        pageRoot._cdnSignatureRefreshed = false
        pageRoot._cdnSlowSamples = 0
        pageRoot.playbackRetryCount = 0
        // 同一 cid 也是有可能的（某些剧情图的分支会指回当前片段），
        // 这种情况也要从 0 重播，所以不做 cid 相同就跳过的短路
        pageRoot.cid = cid
        pageRoot._steinAwaitingStream = true
        danmakuTimer.stop()
        pageRoot.danmakuList.clear()
        pageRoot.danmakuIndex = 0
        pageRoot.lastDanmakuTime = 0
        if (videoDanmakuOverlay) videoDanmakuOverlay.clear()
        scheduleDanmakuRequest(cid)
        var q = pageRoot.currentQualityId > 0 ? pageRoot.currentQualityId : Settings.defaultQuality()
        // 480P 防线：B 站的降级按"连接"标记，切流前把共享池里的空闲连接清掉，
        // 保证这次 playurl 走全新连接（与"关掉视频再打开就恢复清晰度"同一手段）。
        // 互动请求本身已改成一次性 QNAM，这里是双保险
        PlayUrlManager.resetConnectionState()
        PlayUrlManager.getPlayUrl(pageRoot.aid, cid, q)
    }

    function getLevelColor(level) {
        switch (level) {
            case 0:
            case 1: return "#BFBFBF"
            case 2: return "#7FD37F"
            case 3: return "#73C9E5"
            case 4: return "#F7B893"
            case 5: return "#F07C3F"
            case 6: return "#E93B3B"
            default: return "#BFBFBF"
        }
    }

    function levelIconSource(level, senior) {
        // 硬核会员：LV6 带闪电（user-lv6p.svg），优先于普通 LV6
        if (senior === true) return "qrc:/BiliQt/icons/level/user-lv6p.svg"
        return "qrc:/BiliQt/icons/level/user-lv" + (level || 0) + ".svg"
    }

    function isUpAuthor(commentMid) {
        if (!pageRoot.mid || !commentMid) return false
        return String(commentMid) === String(pageRoot.mid)
    }

    function toggleCommentSort() {
        pageRoot.commentSortByHeat = !pageRoot.commentSortByHeat
        loadComments()
    }

    Connections {
        target: Api
        function onVideoTagsReceived(data) {
            try {
                var doc = JSON.parse(data)
                if (doc.code !== 0) return
                var arr = doc.data || []
                var out = []
                for (var i = 0; i < arr.length; i++) {
                    var t = arr[i] || {}
                    if (!t.tag_name) continue
                    out.push({ id: t.tag_id, name: t.tag_name })
                }
                pageRoot.videoTags = out
            } catch (e) {
                console.warn("[VideoPlayerPage] parse tags failed:", e)
            }
        }
    }

    Connections {
        target: PlayUrlManager
        // 字幕轨列表来自 /x/player/wbi/v2（与章节 view_points 同接口），
        // 不在 playurl 响应里。空列表 = 该视频无字幕，设置抽屉的字幕下拉置灰
        function onSubtitleListReady(list) {
            var incoming = list || []
            console.log("[VideoPlayerPage] onSubtitleListReady, count:", incoming.length)
            // 两条路径都会发本信号：wbi/v2（主路径）和 legacy /x/player/v2
            // （进度降级时才走）。wbi/v2 对已登录用户也可能返回空 subtitles
            // （该端点疑似会网关掉字幕字段），所以**空列表不覆盖已拿到的非空
            // 列表**，否则按钮会在前一次拿到字幕后又被清掉
            if (incoming.length === 0 && pageRoot.subtitleTracks.length > 0) return
            pageRoot.subtitleTracks = incoming
            // 换视频/换分P 都重新拉，字幕选择不跨视频保留
            //（不同视频的字幕轨不同，保留索引会指向错误的轨）
            pageRoot.currentSubtitleIndex = -1
        }
        function onVideoDetailReady(detail) {
            
            // 番剧专用获取视频详情元数据（UP主、播放量、点赞数等）
            if (pageRoot._bangumiFetchingVideoInfo) {
                pageRoot._bangumiFetchingVideoInfo = false
                // 填充UP主信息
                pageRoot.upName = detail.ownerName || ""
                pageRoot.upFace = detail.ownerFace || ""
                pageRoot.applyVideoAuthors(detail)
                pageRoot.upPendantImage = detail.ownerPendant || ""
                // view 接口的 owner 通常不下发 official_verify（恒 -1），UP 主认证
                // 主要由 card 接口的 upVipReady 补齐；仅在有效值时才赋值，防止把
                // 先到达的 card 认证信息清掉（两个响应顺序不固定）
                if (detail.ownerVerify !== undefined && detail.ownerVerify >= 0)
                    pageRoot.upVerify = detail.ownerVerify
                pageRoot.mid = detail.ownerMid || pageRoot.mid
                pageRoot.viewCount = pageRoot.formatNumber(detail.view)
                pageRoot.danmakuCount = pageRoot.formatNumber(detail.danmaku)
                pageRoot.rawLikeCount = parseInt(detail.like, 10) || 0
                pageRoot.rawCoinCount = parseInt(detail.coin, 10) || 0
                pageRoot.rawFavoriteCount = parseInt(detail.favorite, 10) || 0
                pageRoot.likeCount = pageRoot.formatNumber(pageRoot.rawLikeCount)
                pageRoot.coinCount = pageRoot.formatNumber(pageRoot.rawCoinCount)
                pageRoot.favoriteCount = pageRoot.formatNumber(pageRoot.rawFavoriteCount)
                pageRoot.shareCount = pageRoot.formatNumber(detail.share)
                pageRoot.pubDate = GlobalState.formatDateTime(detail.pubdate)
                pageRoot.description = detail.description || ""
                // 作者声明（"含AI生成内容"等），空串表示没有
                pageRoot.argueMsg = detail.argueMsg || ""
                pageRoot.noReprint = detail.noReprint === true
                // 填充互动状态
                pageRoot.isLiked = !!detail.reqLike
                pageRoot.isDisliked = !!detail.reqDislike
                pageRoot.isCoined = !!detail.reqCoin
                pageRoot.coinCountToday = pageRoot.isCoined ? 1 : 0
                pageRoot.isFavorited = !!detail.reqFavorite
                pageRoot.isFollowing = (detail.reqAttention === 1) || (detail.reqAttention === 2) || (detail.reqAttention === 6)
                // 填充合集/UGC数据（如果有）
                pageRoot.hasUgcSeason = !!detail.hasUgcSeason
                pageRoot.seasonTitle = detail.seasonTitle || ""
                pageRoot.seasonCurrentIndex = detail.seasonCurrentIndex !== undefined ? detail.seasonCurrentIndex : -1
                if (detail.episodes && detail.episodes.length > 0) {
                    episodesModel.clear()
                    for (var ep = 0; ep < detail.episodes.length; ep++) {
                        episodesModel.append(detail.episodes[ep])
                    }
                }
                // 请求推荐视频和用户关系（延迟到用户切换到推荐标签时再加载）
                if (pageRoot.aid !== "") {
                    pageRoot._relatedLoaded = false
                }
                if (pageRoot.isBangumi) {
                    pageRoot._uploadsLoaded = true  // 番剧不加载投稿
                }
                if (Login.isLoggedIn) {
                    if (pageRoot.aid !== "") {
                        PlayUrlManager.getArchiveRelation(pageRoot.aid, pageRoot.bvid)
                    }
                    if (pageRoot.mid !== "") {
                        InteractionManager.getDefaultFavoriteFolder(pageRoot.aid)
                        InteractionManager.getUserRelation(pageRoot.mid)
                        InteractionManager.getUserFollowers(pageRoot.mid)
                    }
                }
                pageRoot.refreshPivotTabs()
                // 如果用户已经在推荐页，则立即触发懒加载（之前可能因为 isBangumi 状态未就绪而加载了非番剧推荐）
                var curTabIdx = stackIndexOf("推荐")
                if (rightStack.currentIndex === curTabIdx && !pageRoot._relatedLoaded) {
                    pageRoot._relatedLoaded = true
                    loadRelated()
                }
                // 未登录时也需要请求用户关系 / 粉丝数（登录时已在前面 isLoggedIn 块中调用）
                if (!Login.isLoggedIn) {
                    if (pageRoot.mid !== "") {
                        InteractionManager.getUserRelation(pageRoot.mid)
                        InteractionManager.getUserFollowers(pageRoot.mid)
                    }
                }
                if (pageRoot.aid !== "" && pageRoot.cid !== "") {
                    PlayUrlManager.getVideoOnlineCount(pageRoot.aid, pageRoot.cid, pageRoot.bvid)
                }
                // 保持推荐懒加载状态；番剧不加载"投稿"页
                pageRoot._relatedLoaded = pageRoot._relatedLoaded
                pageRoot._uploadsLoaded = true
                // ===== 注意：弹幕请求 (scheduleDanmakuRequest)、评论加载定时器 (commentLoadTimer)、
                //       _pendingLoadComments / _loadingBvid / _commentsLoaded 等已经在 loadData() 的
                //       番剧真实 bvid 分支中统一设置过（L1023-L1026），此处不能重复调用，否则同 CID
                //       弹幕拉两次、且 commentLoadTimer 重入造成重复评论请求与额外 CPU 峰值。=====
                return
            }
            
            // 番剧处理 - 简化：直接使用番剧API返回的所有数据
            if (detail.isBangumi) {

                pageRoot.isBangumi = true
                pageRoot.epId = detail.epId || ""
                pageRoot.seasonType = detail.seasonType || 1
                pageRoot.bangumiTitle = detail.title || detail.bangumiTitle || ""
                pageRoot.bangumiCover = detail.pic || detail.bangumiCover || ""
                pageRoot.bangumiTotalCount = detail.bangumiTotalCount || 0
                pageRoot.bangumiIndexFormat = detail.bangumiIndexFormat || ""
                pageRoot.videoTitle = pageRoot.bangumiTitle
                pageRoot.aid = detail.aid || ""
                pageRoot.cid = detail.cid || ""

                // 从推荐/热门页打开番剧时，redirect_url 只包含 ep_id 没有 season_id，
                // 需要先调用 getBangumiByEpId 获取完整的番剧详情（seasonId + 选集列表），
                // getSeasonDetail 会再 emit 一次 videoDetailReady，届时 seasonId 已填充。
                if ((!detail.seasonId || detail.seasonId === "") && pageRoot.epId !== "") {
                    pageRoot.seasonId = ""
                    PlayUrlManager.getBangumiByEpId(pageRoot.epId)
                    return
                }

                pageRoot.seasonId = detail.seasonId || ""

                // ===== PGC 续播位置（主路径）=====
                // 番剧/影视的观看进度**不在** player 接口里，而是随 season 详情
                // 下发的 result.user_status.progress（last_ep_id + last_time 秒）。
                // C++ 的 parseSeasonDetail 已把它转成毫秒、且只在
                // "last_ep_id == 当前集" 时才写进 detail.lastPlayTime。
                // 必须存到独立属性：紧接着的 loadData() 会把 _pendingSeek 清 0。
                pageRoot._pgcResumeMs = detail.lastPlayTime || 0

                // 番剧/影视的历史播放进度：这条分支下面就直接 return 了，走不到
                // 普通视频那段的 getPlayerDetail，所以必须在这里单独问一次。
                // 而且 PGC 的进度按 ep 存 —— 只传 aid+cid 会被当 UGC 处理、
                // last_play_time 恒为 0，表现就是"番剧打开永远从头播"，
                // 必须带 ep_id（见 PlayUrlManager::getPlayerDetailForBangumi）。
                // 同一个 cid 只问一次：season 详情 / getVideoUrlByBvid 可能各触发
                // 一次 videoDetailReady，重复请求没有意义。
                // 只要求 cid + epId：PGC 的 ep 不一定带 aid（有的为空，有的被解析
                // 成 "0"），拿 aid 当门槛会直接跳过请求 —— 2026-11-28 实测日志里
                // 连一条 getPlayerDetailForBangumi 都没有，就是卡在这个条件上。
                if (pageRoot.cid !== "" && pageRoot.epId !== ""
                        && pageRoot._detailCid !== pageRoot.cid) {
                    pageRoot._detailCid = pageRoot.cid
                    pageRoot.lastPlayTime = 0
                    pageRoot.lastPlayCid = ""
                    pageRoot._historyRestored = false
                    pageRoot._pendingSeek = 0
                    // 把接口类型也打出来（function / undefined）：万一 C++ 没重新构建，
                    // 这里会是 undefined，不用再猜"为什么没有 PlayUrlManager 日志"
                    // aid 只打印、不传参：番剧侧它可能是 season_id 那种假值
                    //（实测 115293582199415），传上去会让接口按 UGC 解析
                    console.warn("[DIAG][VideoPlayerPage] bangumi progress request cid:",
                                 pageRoot.cid, "epId:", pageRoot.epId,
                                 "seasonId:", pageRoot.seasonId, "aid(info only):", pageRoot.aid,
                                 "api:", typeof PlayUrlManager.getPlayerDetailForBangumi)
                    PlayUrlManager.getPlayerDetailForBangumi(pageRoot.cid, pageRoot.epId,
                                                              pageRoot.seasonId)
                }

                // 不在此设置 loadingBvid，让 loadData 正常执行并设置
                // 当设置真实 bvid 时，onBvidChanged 会触发 loadData()
                // loadData 会检测到有真实 bvid 和 cid，从而调用 getSeasonPlayUrl
                var realBvid = detail.bvid || ""
                // 部分电影/番剧 season 接口不返回 bvid：此时不能把 pageRoot.bvid 覆盖成空，
                // 否则会破坏绑定 + 触发 onBvidChanged → loadData 命中 loadingBvid 去重 return → 卡死。
                // 保留原 bvid（假 bvid），由下面的 loadData 走 PGC 路径（PGC 靠 epId+cid，不靠 bvid）
                var bvidUnchanged = (pageRoot.bvid === realBvid) || (realBvid === "")
                if (realBvid !== "") {
                    pageRoot.bvid = realBvid
                }
                pageRoot.cover = pageRoot.bangumiCover
                pageRoot.hasPages = false
                pageRoot.hasUgcSeason = false

                // 从推荐/热门页打开番剧时，bvid 本身就是真实 bvid，
                // 设置 pageRoot.bvid 不会触发 onBvidChanged，需要手动调用 loadData
                // 进入番剧播放路径（getSeasonPlayUrl）
                // realBvid 为空时也走这里（bvidUnchanged 被强制为 true）
                if (bvidUnchanged) {
                    // 防死循环：cid 为空说明 season 详情没解析出可用剧集，
                    // 再调 loadData 只会重发 season 请求无限循环（实测电影场景）
                    if (pageRoot.cid === "") {
                        console.warn("[DIAG][VideoPlayerPage] season detail has no cid, stop loading. seasonId:",
                                     pageRoot.seasonId)
                        pageRoot.loadingBvid = ""
                        pageRoot.loadFailed = true
                        pageRoot.loadErrorMsg = "未获取到剧集信息"
                        return
                    }
                    pageRoot.loadingBvid = ""  // 重置加载状态，确保 loadData 能重新加载
                    loadData()
                }

                return
            }
            
            // ★ 番剧模式下：getVideoUrlByBvid(skipPlayUrl=true) 会再 emit 一次普通视频的 videoDetailReady，
            //   该信号不带 isBangumi=true，但此时 pageRoot.isBangumi 已设为 true。
            //   此时应直接 return，避免再次进入普通视频分支（会重复拉评论/弹幕/用户关系/在线人数/历史进度）
            if (pageRoot.isBangumi) {
                return
            }
            
            // 普通视频处理
            if (detail.bvid !== pageRoot.bvid) {
                return
            }
            pageRoot.loadingBvid = ""
            pageRoot.aid = detail.aid || ""
            
            // 确定最终使用的 CID 和 pageCurrentIndex
            var finalCid = detail.cid || ""
            var finalPageIndex = detail.pageCurrentIndex !== undefined ? detail.pageCurrentIndex : -1
            
            // 如果有待切换的分P CID，使用它代替API返回的默认CID
            if (pageRoot._pendingPageCid !== "") {
                finalCid = pageRoot._pendingPageCid
                finalPageIndex = pageRoot._pendingPageIndex
                pageRoot._pendingPageCid = ""
                pageRoot._pendingPageIndex = -1
            }
            
            pageRoot.cid = finalCid
            // 互动视频标记（view 的 rights.is_stein_gate）。只有为真才去问
            // 剧情图版本——普通视频不该多发一次 player 请求
            pageRoot.isSteinGate = detail.isSteinGate === true
            pageRoot._steinGraphFetching = false
            // 打开/换视频：不论是不是互动视频都把上一份互动状态清干净。
            // 图谱版本也置空，让 syncSteinGraph 重新拉一次起点节点——同一个
            // 互动视频重新打开时旧题目不能留在队列里（否则会立刻弹出来）
            pageRoot.steinGraphVersion = ""
            pageRoot.steinQuestions = []
            pageRoot.steinCurrentChoices = []
            pageRoot.steinOptionsVisible = false
            pageRoot._steinSegmentEnded = false
            pageRoot._steinSegmentEnteredAt = 0
            pageRoot._steinLastPos = -1
            pageRoot._steinStallTicks = 0
            pageRoot._mediaEnded = false
            pageRoot._mediaLastPos = -1
            pageRoot._mediaStallTicks = 0
            // CDN 逃生计数按视频重置（换过签名/换过几个候选是"这次加载"的事）
            pageRoot._cdnFailoverCount = 0
            pageRoot._cdnSignatureRefreshed = false
            pageRoot._cdnSlowSamples = 0
            pageRoot.maybeFetchSteinGraph()
            pageRoot.mid = detail.ownerMid || ""
            pageRoot.videoTitle = detail.title || ""
            pageRoot.upName = detail.ownerName || ""
            pageRoot.upFace = detail.ownerFace || ""
            pageRoot.applyVideoAuthors(detail)
            pageRoot.upPendantImage = detail.ownerPendant || ""
            // view 接口的 owner 通常不下发 official_verify（恒 -1），UP 主认证
            // 主要由 card 接口的 upVipReady 补齐；仅在有效值时才赋值，防止把
            // 先到达的 card 认证信息清掉（两个响应顺序不固定）
            if (detail.ownerVerify !== undefined && detail.ownerVerify >= 0)
                pageRoot.upVerify = detail.ownerVerify
            pageRoot.viewCount = pageRoot.formatNumber(detail.view)
            pageRoot.danmakuCount = pageRoot.formatNumber(detail.danmaku)
            pageRoot.rawLikeCount = parseInt(detail.like, 10) || 0
            pageRoot.rawCoinCount = parseInt(detail.coin, 10) || 0
            pageRoot.rawFavoriteCount = parseInt(detail.favorite, 10) || 0
            pageRoot.likeCount = pageRoot.formatNumber(pageRoot.rawLikeCount)
            pageRoot.coinCount = pageRoot.formatNumber(pageRoot.rawCoinCount)
            pageRoot.favoriteCount = pageRoot.formatNumber(pageRoot.rawFavoriteCount)
            pageRoot.shareCount = pageRoot.formatNumber(detail.share)
            pageRoot.pubDate = GlobalState.formatDateTime(detail.pubdate)
            pageRoot.cover = detail.pic || ""
            pageRoot.description = detail.description || ""
            // 作者声明（"含AI生成内容"等），空串表示没有
            pageRoot.argueMsg = detail.argueMsg || ""
            pageRoot.noReprint = detail.noReprint === true
            pageRoot.isLiked = !!detail.reqLike
            pageRoot.isDisliked = !!detail.reqDislike
            pageRoot.isCoined = !!detail.reqCoin
            pageRoot.coinCountToday = pageRoot.isCoined ? 1 : 0
            pageRoot.isFavorited = !!detail.reqFavorite
            pageRoot.isFollowing = (detail.reqAttention === 1) || (detail.reqAttention === 2) || (detail.reqAttention === 6)

            // 处理合集/分集数据
            pageRoot.hasUgcSeason = !!detail.hasUgcSeason
            pageRoot.seasonTitle = detail.seasonTitle || ""
            pageRoot.seasonCurrentIndex = detail.seasonCurrentIndex !== undefined ? detail.seasonCurrentIndex : -1
            
            // 填充分集列表（选集）
            episodesModel.clear()
            if (detail.episodes && detail.episodes.length > 0) {
                for (var ep = 0; ep < detail.episodes.length; ep++) {
                    episodesModel.append(detail.episodes[ep])
                }
            }
            
            // 处理分P数据
            pageRoot.hasPages = !!detail.hasPages
            pageRoot.pageCurrentIndex = finalPageIndex

            // 处理分段章节（view_points）：无章节为空数组，UI 整体退场
            var vps = detail.viewPoints || []
            var vpList = []
            for (var vi = 0; vi < vps.length; vi++) {
                vpList.push({
                    title: vps[vi].title,
                    from: vps[vi].from,
                    to: vps[vi].to
                })
            }
            pageRoot.viewPoints = vpList
            
            // 填充分P列表
            pagesModel.clear()
            var pagesLength = detail.pages ? detail.pages.length : 0
            if (detail.pages && pagesLength > 0) {
                for (var pg = 0; pg < pagesLength; pg++) {
                    var pageData = detail.pages[pg]
                    pagesModel.append(pageData)
                }
            } else {
            }

            // ★ 强制刷新标签UI（在所有数据加载完成后）
            pageRoot.refreshPivotTabs()

            // 重置历史进度相关状态，稍后通过 /x/player/wbi/v2 获取
            pageRoot.lastPlayTime = 0
            pageRoot.lastPlayCid = ""
            pageRoot._historyRestored = false
            pageRoot._lastReportedProgress = -1
            pageRoot._pendingSeek = 0

            // 调用 /x/player/wbi/v2 获取历史播放进度与分段章节
            // （view_points 未登录也返回；last_play_time 未登录时为 0，QML 侧已兼容）
            if (pageRoot.aid !== "" && pageRoot.cid !== "") {
                PlayUrlManager.getPlayerDetail(pageRoot.aid, pageRoot.cid, pageRoot.bvid)
            }

            // 如果 Web 详情接口没有返回 req_user，且已登录，再补充调用 archive/relation 获取互动状态
            if (Login.isLoggedIn && !detail.hasReqUser && pageRoot.aid !== "") {
                PlayUrlManager.getArchiveRelation(pageRoot.aid, pageRoot.bvid)
            }
            pageRoot.loadRetryCount = 0
            pageRoot.loadErrorMsg = ""
            pageRoot.loadFailed = false
            if (Login.isLoggedIn) {
                InteractionManager.getDefaultFavoriteFolder(pageRoot.aid)
            }
            InteractionManager.getUserRelation(pageRoot.mid)
            InteractionManager.getUserFollowers(pageRoot.mid)
            if (pageRoot.aid !== "" && pageRoot.cid !== "") {
                PlayUrlManager.getVideoOnlineCount(pageRoot.aid, pageRoot.cid, pageRoot.bvid)
            }
            // 关键优化：延迟加载评论、推荐、投稿，避免动画卡顿
            pageRoot._commentsLoaded = false
            pageRoot._relatedLoaded = false
            pageRoot._uploadsLoaded = false
            pageRoot._pendingLoadComments = true
            pageRoot._needLoad = true
            pageRoot._loadingBvid = pageRoot.bvid
            pageRoot._loadingMid = pageRoot.mid
            commentLoadTimer.start()
            scheduleDanmakuRequest(pageRoot.cid)
        }
        function onSeasonEpisodesReady(episodes, currentCid, currentIndex) {
            
            // 填充番剧选集列表到 pagesModel
            pagesModel.clear()
            for (var i = 0; i < episodes.length; i++) {
                var ep = episodes[i]
                pagesModel.append({
                    "cid": ep.cid,
                    "page": i + 1,
                    "epIndex": ep.epIndex || "",
                    "part": ep.indexTitle || ep.title || ("第" + (i + 1) + "集"),
                    "duration": ep.duration || 0,
                    "epId": ep.epId,
                    "isReleased": ep.isReleased,
                    "aid": ep.aid || "",
                    "bvid": ep.bvid || "",
                    "badge": ep.badge || ""
                })
            }
            
            // 设置当前索引
            pageRoot.pageCurrentIndex = currentIndex >= 0 ? currentIndex : 0
            pageRoot.hasPages = episodes.length > 0
            
            // 刷新标签
            pageRoot.refreshPivotTabs()
        }
        function onVideoOnlineCountReady(text) {
            pageRoot.onlineCount = text || ""
        }
        function onVideoPageListReady(pages, currentCid, currentIndex) {
            
            // 如果主接口已经返回了分P数据，就不覆盖
            if (pageRoot.pagesModel.count > 1) {
                return
            }
            
            // 填充从 /x/player/pagelist 获取的分P列表
            pagesModel.clear()
            for (var pg = 0; pg < pages.length; pg++) {
                pagesModel.append(pages[pg])
            }
            
            // 更新分P状态
            if (pages.length > 1) {
                pageRoot.hasPages = true
                // 尝试找到当前分P的索引
                var foundIndex = -1
                for (var i = 0; i < pages.length; i++) {
                    if (pages[i].cid === pageRoot.cid) {
                        foundIndex = i
                        break
                    }
                }
                pageRoot.pageCurrentIndex = foundIndex >= 0 ? foundIndex : (currentIndex >= 0 ? currentIndex : 0)
                
                // 强制刷新标签UI
                pageRoot.refreshPivotTabs()
            }
        }
        function onArchiveRelationReady(relation) {
            pageRoot.isLiked = !!relation.like
            pageRoot.isDisliked = !!relation.dislike
            pageRoot.isCoined = !!relation.coin
            pageRoot.coinCountToday = pageRoot.isCoined ? 1 : 0
            pageRoot.isFavorited = !!relation.favorite
        }
        function onPlayerDetailReady(detail) {
            var lastPlayTime = detail.lastPlayTime || 0
            var lastPlayCid = detail.lastPlayCid || ""
            pageRoot.lastPlayTime = lastPlayTime
            pageRoot.lastPlayCid = lastPlayCid

            // 分段章节（view_points）：章节只在 player/wbi/v2 接口返回，
            // 覆盖 videoDetailReady 里解析的空列表（该接口无此字段）
            var vps = detail.viewPoints || []
            var vpList = []
            for (var vi = 0; vi < vps.length; vi++) {
                vpList.push({
                    title: vps[vi].title,
                    from: vps[vi].from,
                    to: vps[vi].to
                })
            }
            pageRoot.viewPoints = vpList

            if (lastPlayTime > 0) {
                var historyMs = lastPlayTime
                // 如果历史记录的 cid 不是当前分 P，说明上次看的是其他分 P
                if (lastPlayCid !== "" && lastPlayCid !== pageRoot.cid) {
                    // 不自动跳转，只记录（用户可手动切到对应分 P）
                    pageRoot._pendingSeek = 0
                    return
                }
                // 限制在视频时长范围内
                var maxMs = mpvPlayer.duration > 0 ? mpvPlayer.duration : (pageRoot.videoDuration > 0 ? pageRoot.videoDuration * 1000 : 0)
                if (maxMs > 0 && historyMs >= maxMs) {
                    historyMs = Math.max(0, maxMs - 3000)
                }
                pageRoot._pendingSeek = Math.floor(historyMs)
                // 如果视频已经在播放，立即 seek
                if (mpvPlayer.hasVideo && mpvPlayer.duration > 0) {
                    pageRoot.doSeek(pageRoot._pendingSeek)
                    mpvPlayer.play()
                    // 空降让路：抬高护栏到恢复位置 +1.5s，避免恢复瞬间
                    // （若历史位置恰落在标注片段内）被空降跳过立即覆盖
                    pageRoot._sponsorSkipGuardMs = Math.max(pageRoot._sponsorSkipGuardMs,
                                                            pageRoot._pendingSeek + 1500)
                    pageRoot._pendingSeek = 0
                    pageRoot._historyRestored = true
                }
            }
        }
        function onPlayUrlReady(info) {
            loadWatchdog.stop()
            pageRoot._loadWatchdogFired = 0
            pageRoot.videoUrlInfo = info
            pageRoot.currentQuality = info.qualityName || ""
            pageRoot.currentQualityId = info.qualityId || 0
            // 实际生效的音频档位：下拉框按它选中，用户才能看到"现在是多少 K"
            pageRoot.currentAudioId = info.audioId || 0
            if (audioQualityCombo) audioQualityCombo.syncIndex()
            // 新流就绪：互动片段切换完成，此后 position/duration 才是本片段的
            pageRoot._steinAwaitingStream = false
            // 新流的"已播完"状态从零开始：不重置的话换了视频/换了清晰度后
            // 滑块会被 displayPositionMs 一直钉在结尾
            pageRoot._mediaEnded = false
            pageRoot._mediaLastPos = -1
            pageRoot._mediaStallTicks = 0
            // 互动视频：playurl 不下发图谱版本（实测没有 interaction 字段），
            // 这里只触发一次 player 接口查询，拿到版本后再开始互动逻辑
            pageRoot.maybeFetchSteinGraph()
            pageRoot.videoDuration = info.duration || 0
            // 新流准备就绪，重置播放级重试状态
            pageRoot.playbackRetryCount = 0
            pageRoot._retryingPlayback = false
            pageRoot._audioLossRetries = 0
            pageRoot._lastAudioLossAt = 0
            playbackRetryTimer.stop()
            // 新流（换视频/换清晰度/换音质）重新尝试"音频跟随视频 CDN"：
            // 上一次可能因目标 host 上缺这个音频对象被自动关掉，新流值得再试
            mpvPlayer.audioCdnAlign = true
            // seek 看门狗复位（旧流上的 seek 目标对新流无意义）
            pageRoot._seekRequestedAt = 0
            pageRoot._seekPendingMs = 0
            // 新流上进度条重新跟随真实位置（清掉上一条流遗留的显示锁定）
            pageRoot._seekDisplayMs = -1
            // 播放停滞看门狗复位（新流重新计数）
            pageRoot._playbackStallTicks = 0
            pageRoot._lastPlaybackPos = -1
            pageRoot._playbackStallRecoverCount = 0
            // 切换清晰度/编码前保存的进度，等 fileLoaded 信号后再 seek
            if (pageRoot._switchingStream) {
                pageRoot._pendingSeek = pageRoot._savedPosition
                pageRoot._switchingStream = false
                pageRoot._savedPosition = 0
            }
            // 首次加载时 _pendingSeek 已在 onPlayerDetailReady 中设置为服务器历史进度
            // 先清理旧源，避免重复打开同一视频时 mpv 不重新加载
            mpvPlayer.stop()
            mpvPlayer.source = ""
            mpvPlayer.audioSource = ""
            // 优先使用 FLV（音视频合一），否则使用 DASH 分离的音视频 URL
            if (info.flvUrl && info.flvUrl !== "") {
                mpvPlayer.source = info.flvUrl
                mpvPlayer.audioSource = ""
            } else if (info.videoUrl && info.videoUrl !== "") {
                mpvPlayer.source = info.videoUrl
                mpvPlayer.audioSource = info.audioUrl || ""
            } else {
                // [DIAG] 空流：playurl 返回无可用流（版权/付费/试看限制或风控），静默黑屏的根因定位
                console.warn("[DIAG][onPlayUrlReady] EMPTY stream! flvUrl empty + videoUrl empty, qualityId:",
                             info.qualityId, "cid:", pageRoot.cid, "isBangumi:", pageRoot.isBangumi)
            }
            // 记录本次实际使用的 CDN host，并启动首帧看门狗：
            // 3 秒还不出画面就判这条线路不通，直接换下一个候选（不发探测请求）
            pageRoot._cdnHostInUse = pageRoot.urlHostOf(mpvPlayer.source)
            pageRoot._firstFrameSeen = false
            // 码率基准 + 打分计数都按本次流重置（P1a）
            pageRoot._videoBandwidth = info.videoBandwidth || 0
            pageRoot._cdnSlowSamples = 0
            firstFrameWatchdog.restart()
            mpvPlayer.play()
            if (Login.isLoggedIn && pageRoot.aid !== "" && pageRoot.cid !== "") {
                // 不再上报 progress=0：它会覆盖服务器存储的历史进度（上次看到
                // 一半 → 打开即清零 → 快速退出时进度丢失 → 下次无法恢复）。
                // "在看"状态由 position>=5s 的首次上报与 15s 心跳维持
                // 启动心跳定时器，持续同步播放进度
                heartbeatTimer.start()
            }
        }
        // 剧情图版本号（来自 player 接口）。空串 = 不是互动视频 / 接口没给，
        // 直接放弃互动逻辑，按普通视频播
        function onSteinGraphVersionReady(graphVersion) {
            pageRoot._steinGraphFetching = false
            var gv = graphVersion || ""
            if (gv === "") {
                pageRoot.steinGraphVersion = ""
                return
            }
            pageRoot.syncSteinGraph(gv)
        }
        // 互动节点数据到达。这批题目属于**当前正在播的片段**（切片段时就是拿
        // 它的 incoming edge 去问的），只有该片段播完才允许弹——不能再用
        // position/duration 现判：切流后的一小段时间里这两个值还是上一段的
        // （停在结尾），会把刚起播误判成已播完，表现就是"选完立刻又弹一遍选项"。
        // 数据比结尾判定晚到时在这里补弹
        function onSteinEdgeInfoReady(questions) {
            pageRoot.steinQuestions = questions || []
            if (pageRoot._steinAwaitingStream) return
            if (!pageRoot._steinSegmentEnded) return
            pageRoot.showSteinQuestion()
        }
        function onRelatedVideosReady(videos) {
            // 如果普通视频推荐返回0，但当前是番剧模式，则改用番剧推荐API重试
            if (videos.length === 0 && pageRoot.isBangumi && pageRoot.seasonId && !pageRoot._relatedRetryBangumi) {
                pageRoot._relatedRetryBangumi = true
                pageRoot._relatedLoaded = false
                PlayUrlManager.getBangumiRecommendations(pageRoot.seasonId)
                return
            }
            pageRoot.recommendModel.clear()
            for (var i = 0; i < videos.length; i++) {
                var v = videos[i]
                // 区分番剧推荐卡片 vs 普通视频卡片
                var isBangumiCard = !!(v.isBangumiCard) || !!(v.isBangumi && (v.epId && v.seasonId))
                pageRoot.recommendModel.append({
                    bvid: v.bvid || "",
                    title: v.title || "",
                    cover: v.pic || "",
                    author: v.author || "",
                    views: pageRoot.formatNumber(v.play),
                    danmakus: pageRoot.formatNumber(v.danmaku),
                    duration: pageRoot.formatDuration(v.duration),
                    pubDate: GlobalState.formatDateTime(v.pubdate),
                    badgeText: v.badgeText || "",
                    epId: v.epId || "",
                    seasonId: v.seasonId || "",
                    cid: v.cid || "",
                    aid: v.aid || "",
                    isBangumi: !!(v.epId && v.seasonId),
                    // ====== 番剧推荐卡片专用字段 ======
                    isBangumiCard: isBangumiCard,
                    score: v.score || 0,
                    followCount: pageRoot.formatNumber(v.follow),   // 追番数（格式化后）
                    updateInfo: v.updateInfo || ""
                })
            }
        }
        function onUserUploadedVideosReady(videos, currentPage, totalPages) {
            pageRoot.uploadPage = currentPage || 1
            pageRoot.uploadTotalPages = totalPages || 1
            pageRoot.uploadModel.clear()
            for (var i = 0; i < videos.length; i++) {
                var v = videos[i]
                pageRoot.uploadModel.append({
                    bvid: v.bvid || "",
                    title: v.title || "",
                    cover: v.pic || "",
                    author: v.author || pageRoot.upName,
                    views: pageRoot.formatNumber(v.play),
                    danmakus: pageRoot.formatNumber(v.danmaku),
                    duration: pageRoot.formatDuration(v.duration),
                    pubDate: GlobalState.formatDateTime(v.pubdate),
                    badgeText: v.badgeText || ""
                })
            }
        }
        function onErrorOccurred(error) {
            console.warn("[VideoPlayerPage] PlayUrlManager error:", error)
            pageRoot.loadingBvid = ""
            pageRoot.loadErrorMsg = error
            
            // ===== 番剧回退 / 反死循环修复 =====
            // 仙王的日常生活 第二季 这类 PGC 番剧：
            //   普通 /x/player/wbi/playurl 返回 "啥都没有"（啥都木有 / "无" 等变体也一起匹配），
            //   必须走 /pgc/player/web/playurl（getSeasonPlayUrl），否则 fallback→real bvid→普通接口 的死循环。
            var isBangumi = pageRoot.isBangumi
            var hasBangumiEpId = pageRoot.epId
            var currentBvid = pageRoot.bvid || ""
            var isFakeBvid = currentBvid.indexOf("bangumi_") === 0
            if (isBangumi && hasBangumiEpId) {
                var errStr = String(error || "")
                // 匹配"啥都没有 / 啥都木有 / 无数据 / 空响应 / mid=0"等普通接口失败的典型错误字串
                // 也包括 parsePlayUrlData 的 "Failed to parse play URL" / 解析失败 / 清晰度提升失败 这类
                var normalApiFailed = (errStr.indexOf("啥都") >= 0) ||
                                      (errStr.indexOf("没有") >= 0) ||
                                      (errStr.indexOf("木有") >= 0) ||
                                      (errStr.indexOf("无数据") >= 0) ||
                                      (errStr.indexOf("mid=0") >= 0) ||
                                      (errStr.indexOf("-404") >= 0) ||
                                      (errStr.indexOf("未找到") >= 0) ||
                                      (errStr.indexOf("Failed to parse") >= 0) ||
                                      (errStr.indexOf("解析失败") >= 0) ||
                                      (errStr.indexOf("解析错误") >= 0) ||
                                      (errStr.indexOf("清晰度提升失败") >= 0) ||
                                      (errStr.indexOf("只能480P") >= 0) ||
                                      (errStr.indexOf("只能用PGC") >= 0)
                // 番剧专用路径的重入计数（同一个 epId + cid 元组）
                var loopKey = String(hasBangumiEpId) + "|" + String(pageRoot.cid || "")
                if (pageRoot.__bangumiLoopKey !== loopKey) {
                    pageRoot.__bangumiLoopKey = loopKey
                    pageRoot.__bangumiPlayLoopCount = 0
                }
                if (normalApiFailed && (pageRoot.__bangumiPlayLoopCount || 0) < 2) {
                    pageRoot.__bangumiPlayLoopCount = (pageRoot.__bangumiPlayLoopCount || 0) + 1
                    console.warn("[VideoPlayerPage] normal video API failed for bangumi (loop=",
                                 pageRoot.__bangumiPlayLoopCount, "), force PGC-only playurl path. epId=",
                                 hasBangumiEpId, "cid=", pageRoot.cid, "err:", errStr)
                    // 标记：下一次 loadData real-bvid 分支，直接走 PGC getSeasonPlayUrl，不再尝试普通 getPlayUrl
                    pageRoot.__forcePgcPlayUrl = true
                    pageRoot.loadRetryCount = 0
                    // 重新触发 loadData（走 isFakeBvid=true 分支 → season detail → 回来时命中 __forcePgcPlayUrl）
                    var bangumiKey = "bangumi_" + hasBangumiEpId
                    pageRoot.bvid = bangumiKey
                    pageRoot.isBangumi = true
                    pageRoot.epId = hasBangumiEpId
                    return
                }
                if (normalApiFailed) {
                    // 到了这里：已经 loop 了 2 次 PGC 回退仍然失败 → 直接用 PGC 专用接口，不再走 onBvidChanged 再回绕一圈
                    console.warn("[VideoPlayerPage] PGC fallback still failed after 2 loops, directly calling getSeasonPlayUrl. epId=",
                                 hasBangumiEpId, "cid=", pageRoot.cid)
                    var q = pageRoot.currentQualityId > 0 ? pageRoot.currentQualityId : 80
                    PlayUrlManager.getSeasonPlayUrl(pageRoot.cid || "", q,
                                                    String(hasBangumiEpId),
                                                    pageRoot.seasonType || 1,
                                                    "",     // bvid：直接调用不要再触发普通链路
                                                    "",     // aid：同上
                                                    true /* forceMaxQuality：回退重试 → 用 qn=120 */,
                                                    pageRoot.seasonId || "")
                    return
                }
            }

            // ===== 非番剧错误 + 兜底的 unrecognized bangumi 错误（也用 loopCount 限次，≤2） =====
            if (isBangumi && hasBangumiEpId && !isFakeBvid) {
                var loopKey2 = String(hasBangumiEpId) + "|" + String(pageRoot.cid || "")
                if (pageRoot.__bangumiLoopKey !== loopKey2) {
                    pageRoot.__bangumiLoopKey = loopKey2
                    pageRoot.__bangumiPlayLoopCount = 0
                }
                // 无论 normalApiFailed 是否命中，只要是番剧 real-bvid 模式下的错误，统归为一次 loop
                if ((pageRoot.__bangumiPlayLoopCount || 0) < 2) {
                    pageRoot.__bangumiPlayLoopCount = (pageRoot.__bangumiPlayLoopCount || 0) + 1
                    console.warn("[VideoPlayerPage] bangumi load error (unrecognized string), try PGC path. loopCount=",
                                 pageRoot.__bangumiPlayLoopCount, "err:", String(error || "").slice(0, 120))
                    pageRoot.__forcePgcPlayUrl = true
                    var bk = "bangumi_" + hasBangumiEpId
                    pageRoot.bvid = bk
                    pageRoot.isBangumi = true
                    pageRoot.epId = hasBangumiEpId
                    return
                } else {
                    console.warn("[VideoPlayerPage] bangumi load error (unrecognized) hit loop limit (2x) — will NOT retry, show error.")
                }
            }

            pageRoot.loadRetryCount += 1
            if (pageRoot.loadRetryCount <= 3) {
                retryTimer.start()
            } else {
                pageRoot.loadFailed = true
                console.warn("[VideoPlayerPage] loadData failed after 3 retries")
            }
        }
        function onUpVipReady(vipType, faceNft, verifyType) {
            pageRoot.upVipType = vipType || 0
            pageRoot.upHasCollect = faceNft === true
            // UP 主认证来自 card 接口（view 接口的 owner 不下发 official_verify，
            // 实测只有 mid/name/face）。>=0 才覆盖：详情响应与 card 响应到达
            // 顺序不固定，避免把已拿到的认证值清回 -1
            if (verifyType !== undefined && verifyType >= 0)
                pageRoot.upVerify = verifyType
        }
        function onUpPendantReady(pendantImage) {
            pageRoot.upPendantImage = pendantImage || ""
        }
        // 投稿数来自 card 接口（与粉丝数不是同一个请求，到达顺序不固定，
        // 显示时两个都就绪才拼接）
        function onUpArchiveCountReady(count) {
            pageRoot.upArchiveCount = count > 0 ? count : 0
        }
        function onQualityListReady(list) {
            pageRoot.qualityList = list
        }
        // 音质档位（来自本次 playurl 的 dash.audio，只含视频真实提供的档位）
        function onAudioQualityListReady(list) {
            pageRoot.audioQualityOptions = list || []
            if (audioQualityCombo) audioQualityCombo.syncIndex()
        }
    }

    Connections {
        target: CommentManager
        function onCommentsReady(comments, page, total, sort, hasNextPage, oid) {
            // 过滤其他评论面板（如动态详情页）的响应：两处 Connections 监听
            // 同一信号，无归属过滤时会互相覆盖对方的评论模型
            if (String(oid) !== String(pageRoot.aid)) return
            // 空尾页回退：热度排序下服务端 is_end/next_offset 不精确，
            // 最后一个有内容的页仍可能报"有下一页"，再翻一页实际返回 0 条。
            // 此时保留上一页内容、页码回退一页并禁用"下一页"，
            // 而不是清空列表显示一个空尾页。预取机制正常时用户到不了这一步
            //（预取已提前禁用按钮），此处兜底预取返回前的点击竞态
            if (comments.length === 0 && pageRoot.commentPage > 1) {
                pageRoot.commentPage -= 1
                pageRoot.commentLoadingMore = false
                pageRoot.commentHasNextPage = false
                return
            }
            if (page > 0) {
                pageRoot.commentPage = page
            }
            pageRoot.commentLoadingMore = false
            pageRoot.commentLoading = false
            // 只在第一页或尚未有总数时更新主评论总数，避免翻页到最后一页时比例失真导致页数跳变
            if (pageRoot.commentPage <= 1 || pageRoot.commentTotal <= 0) {
                pageRoot.commentTotal = total || comments.length
            }
            // hasNextPage 来自 API cursor.is_end/next_offset（权威）；
            // 数量判断（>=20）会因服务端每页返回数不固定而提前终止翻页
            if (hasNextPage !== undefined) {
                pageRoot.commentHasNextPage = hasNextPage && comments.length > 0
            } else {
                pageRoot.commentHasNextPage = comments.length >= 20
            }
            
            // ★ 评论数量更新后强制刷新标签，确保"评论XXX"数字正确
            pageRoot.refreshPivotTabs()
            pageRoot.commentModel.clear()
            for (var i = 0; i < comments.length; i++) {
                var c = comments[i]
                // 把视频 aid 存进 model，delegate 里用 model.aid 访问
                c.aid = pageRoot.aid
                // 展开状态直接放在 model 里；子评论列表用 JSON 字符串存储，
                // ListModel 不能直接存 JS 数组角色，会报 unsupported data type
                c.repliesExpanded = false
                c.repliesJson = JSON.stringify([])
                c.repliesPage = 1
                // atNames 数组同理：ListModel 会把数组角色转成嵌套模型对象
                //（.length 失效导致染色循环不执行），序列化为 JSON 字符串
                c.atNamesJson = JSON.stringify(c.atNames || [])
                delete c.atNames
                pageRoot.commentModel.append(c)
            }
            // 数据就位后再复位滚动：避免"先滚回顶部、再等加载"的两段式跳动
            if (commentFlickable) commentFlickable.contentY = 0
            // 预取下一页：后台探明真实尾页（空尾页提前禁用"下一页"），
            // 命中缓存时翻页零网络延迟
            if (pageRoot.commentHasNextPage) {
                CommentManager.prefetchComments(pageRoot.aid, 1, pageRoot.commentPage + 1, 20, sort)
            }
        }
        function onPrefetchReady(oid, sort, page, hasContent) {
            // 只处理本视频评论的预取结果（排序切换期间的旧预取按 sort 过滤）
            if (String(oid) !== String(pageRoot.aid)) return
            if (sort !== (pageRoot.commentSortByHeat ? 2 : 1)) return
            // 预取的是当前页+1；返回空说明当前页即真实尾页，
            // 无需用户点一次"下一页"才发现
            if (page !== pageRoot.commentPage + 1) return
            if (!hasContent)
                pageRoot.commentHasNextPage = false
        }
        function onSubCommentsReady(rootRpid, comments) {
            var targetRpid = String(rootRpid || "")
            for (var i = 0; i < pageRoot.commentModel.count; i++) {
                var item = pageRoot.commentModel.get(i)
                if (String(item.rpid || "") === targetRpid) {
                    pageRoot.commentModel.setProperty(i, "repliesJson", JSON.stringify(comments))
                    pageRoot.commentModel.setProperty(i, "repliesExpanded", true)
                    break
                }
            }
        }
        function onCommentSent(success, message) {
            if (!success) {
                console.warn("[VideoPlayerPage] send comment failed:", message)
            }
        }
        function onCommentPosted(success, message, comment, root, parent) {
            if (!success || !comment || !comment.rpid) {
                console.warn("[VideoPlayerPage] commentPosted invalid data")
                return
            }
            // 统一补充模型里需要的辅助字段
            comment.aid = pageRoot.aid
            comment.repliesExpanded = false
            comment.repliesJson = JSON.stringify([])
            comment.repliesPage = 1
            // atNames 数组过 ListModel 会变嵌套模型对象，序列化（同上）
            comment.atNamesJson = JSON.stringify(comment.atNames || [])
            delete comment.atNames

            var rootId = String(root || "")
            if (rootId === "" || rootId === "0") {
                // 主评论：插到最前面，并更新总数
                pageRoot.commentModel.insert(0, comment)
                pageRoot.commentTotal = (pageRoot.commentTotal || 0) + 1
            } else {
                // 子评论：找到根评论，追加到其 repliesJson 并展开
                for (var i = 0; i < pageRoot.commentModel.count; i++) {
                    var item = pageRoot.commentModel.get(i)
                    if (String(item.rpid || "") === rootId) {
                        var list = JSON.parse(item.repliesJson || "[]") || []
                        list.push(comment)
                        pageRoot.commentModel.setProperty(i, "repliesJson", JSON.stringify(list))
                        pageRoot.commentModel.setProperty(i, "repliesExpanded", true)
                        pageRoot.commentModel.setProperty(i, "count", (item.count || 0) + 1)
                        break
                    }
                }
            }
        }
        function onActionSuccess(action, rpid, success, message) {
            // 点赞/点踩失败此前被完全吞掉（这里是空函数）：用户点了没反应、
            // 界面上的计数还已经乐观地加过了，只能干看着。失败一律给提示；
            // 成功不提示（计数与图标的变化本身就是反馈）。
            if (!success) {
                pageInfoBar.showWarning((message && message.length > 0) ? message : "操作失败")
            }
        }
        function onErrorOccurred(error) {
            console.warn("[VideoPlayerPage] CommentManager error:", error)
            pageRoot.commentLoadingMore = false
            // 首屏请求失败也要落闸，否则空列表会永远停在「正在加载评论...」
            pageRoot.commentLoading = false
        }
    }

    Connections {
        target: InteractionManager
        function onActionSuccess(action, message) {
            if (action === "coin") {
                pageRoot.coinCountToday += pageRoot.lastCoinMultiply
                pageRoot.rawCoinCount += pageRoot.lastCoinMultiply
                pageRoot.coinCount = pageRoot.formatNumber(pageRoot.rawCoinCount)
                // 投币成功即点亮按钮（投 1 个也变蓝）
                pageRoot.isCoined = true
                pageInfoBar.showSuccess(message)
            }
        }
        function onActionFailed(action, error) {
            console.warn("[VideoPlayerPage] InteractionManager action failed:", action, error)
            // default_folder 是后台预检查（页面加载时自动触发），失败时不弹警告；
            // 仅在用户手动点击收藏按钮时才提示
            if (action === "default_folder") {
                if (pageRoot.pendingFavoriteClick) {
                    pageInfoBar.showWarning(error)
                    pageRoot.pendingFavoriteClick = false
                }
                return
            }
            pageInfoBar.showWarning(error)
            if (action === "favorite") {
                pageRoot.rawFavoriteCount += pageRoot.isFavorited ? -1 : 1
                pageRoot.favoriteCount = pageRoot.formatNumber(pageRoot.rawFavoriteCount)
                pageRoot.isFavorited = !pageRoot.isFavorited
            } else if (action === "like") {
                pageRoot.rawLikeCount += pageRoot.isLiked ? -1 : 1
                pageRoot.likeCount = pageRoot.formatNumber(pageRoot.rawLikeCount)
                pageRoot.isLiked = !pageRoot.isLiked
            } else if (action === "dislike") {
                pageRoot.isDisliked = pageRoot.lastDislikeOldDisliked
                if (pageRoot.isLiked !== pageRoot.lastDislikeOldLiked) {
                    pageRoot.isLiked = pageRoot.lastDislikeOldLiked
                    if (pageRoot.lastDislikeOldLiked) {
                        pageRoot.rawLikeCount += 1
                    } else {
                        pageRoot.rawLikeCount -= 1
                    }
                    pageRoot.likeCount = pageRoot.formatNumber(pageRoot.rawLikeCount)
                }
            } else if (action === "follow" || action === "unfollow") {
                pageRoot.isFollowing = !pageRoot.isFollowing
            }
        }
        function onRelationReady(followed, attribute) {
            pageRoot.isFollowing = followed
        }
        function onDefaultFavoriteFolderReady(fid, name) {
            pageRoot.defaultFavoriteFid = fid
            if (pageRoot.pendingFavoriteClick) {
                pageRoot.pendingFavoriteClick = false
                InteractionManager.favoriteVideo(pageRoot.aid, pageRoot.defaultFavoriteFid, 1)
                pageRoot.rawFavoriteCount += 1
                pageRoot.favoriteCount = pageRoot.formatNumber(pageRoot.rawFavoriteCount)
                pageRoot.isFavorited = true
            }
        }
        function onUserFollowersReady(count) {
            pageRoot.upFans = count > 0 ? pageRoot.formatFans(count) : ""
        }
    }

    // 空降助手：查询结果回调（含空结果 = 该视频无标注/查询失败）
    Connections {
        target: SponsorBlockManager
        function onSegmentsReady(bvid, cid, segments) {
            // 过期响应（期间已切视频/切P）：丢弃
            if (bvid !== pageRoot.bvid || cid !== pageRoot.cid) return
            pageRoot.sponsorSegments = segments || []
        }
        // 排行榜昵称从服务器取回（或本地改成功后）：回填设置抽屉里的输入框。
        // 用户正在输入时不抢焦点里的内容
        function onUserNameChanged() {
            if (sponsorNameField && !sponsorNameField.activeFocus)
                sponsorNameField.text = pageRoot.sponsorNameForDisplay(SponsorBlockManager.userName)
        }
        function onUsernameResult(ok, message) {
            if (ok) pageInfoBar.showSuccess(message)
            else pageInfoBar.showWarning(message)
        }
    }

    // 监听 App 的 bangumiOpenRequested：推荐卡片点击后，在当前播放器页切换到新番剧
    Connections {
        target: App
        function onBangumiOpenRequested(bvid, epId, seasonId, title) {
            if (!pageRoot.visible) return

            pageRoot.clearData()

            // ① 先覆盖番剧跳转参数
            pageRoot.isBangumi = true
            pageRoot.epId = epId || ""
            pageRoot.seasonId = seasonId || ""
            pageRoot.seasonType = 0
            pageRoot.bangumiTitle = title || ""

            // ② 构造用于去重的假 bvid，格式和 loadData 内部的 bangumiKey 完全一致：
            //    - 有 epId: bangumi_{epId}
            //    - 无 epId: bangumi_s{seasonId}
            var needFakeKey = !bvid || bvid === "" || bvid.indexOf("bangumi_") === 0
            var videoBvid
            if (needFakeKey) {
                if (pageRoot.epId && pageRoot.epId !== "") videoBvid = "bangumi_" + pageRoot.epId
                else if (pageRoot.seasonId && pageRoot.seasonId !== "") videoBvid = "bangumi_s" + pageRoot.seasonId
                else videoBvid = "bangumi_s" + Math.floor(Math.random() * 1000000)
            } else {
                videoBvid = bvid
            }

            // ③ 关键：一次性给 bvid 和 loadingBvid 赋值，避免 set bvid 后触发 onBvidChanged 再跑 loadData，
            //    紧接着我们又手动调 loadData，导致加载2次造成卡顿。这里 loadingBvid 先设成假 key，
            //    onBvidChanged 里的 loadData 会命中 "already loading bangumi" 直接 return（相当于屏蔽掉这一次），
            //    然后我们立刻清空 loadingBvid 并调 loadData，保证真正执行1次。
            pageRoot.loadingBvid = videoBvid       // ← 先放占位，用于吞掉 onBvidChanged 的 loadData
            pageRoot._loadingBvid = videoBvid
            pageRoot.bvid = videoBvid              // ← 触发 onBvidChanged → loadData，但被 loadingBvid 命中直接 return
            pageRoot.loadingBvid = ""              // ← 立刻清空，让我们下面手动调的 loadData 能完整执行
            pageRoot._loadingBvid = ""

            pageRoot._needLoad = true
            pageRoot.loadData()
        }
    }

    RowLayout {
        id: mainLayout
        anchors.fill: parent
        anchors.margins: Theme.spacingMedium
        spacing: Theme.spacingMedium

        // ========== 左侧：视频播放区 + 视频信息 ==========
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 560

            // ---- 视频播放容器 ----
            Rectangle {
                    id: videoContainer
                    anchors.fill: parent
                    anchors.bottomMargin: pageRoot.isFullScreen ? 0 : bottomPanel.height + pageRoot.smallSpacing
                    radius: 10
                    clip: true
                    color: "#000000"

                // 播放器层：videoContainer 的第一个子项（始终最底层）。
                // 小窗往返的 reparent 挂载点：reparent 会把项追加到目标容器
                // 子项列表末尾，直接挂回 videoContainer 会把播放器排到控制栏/
                // 弹窗等兄弟层之后（视频盖住控制栏）；改用负 z 压底则子项会
                // 绘制到父项自身背景之下，被容器黑色背景挡住（播放区黑屏）。
                // 挂回这个专用底层容器后叠层关系与初始声明完全一致，
                // z 无需任何调整。
                Item {
                    id: playerLayer
                    anchors.fill: parent
                }

                MpvObject {
                    id: mpvPlayer
                    anchors.fill: parent
                    volume: pageRoot.volume
                    // 点播片段自然播完（EOF）。互动视频据此停住并弹分支选项；
                    // 普通视频这里是空操作，EOF 后本来就停在结尾。
                    // 切片段瞬间旧流的 EOF 要忽略，否则会拿上一段的题目弹出来
                    onPlaybackFinished: {
                        if (pageRoot._steinAwaitingStream) return
                        if (pageRoot.steinGraphVersion === "") return
                        // EOF 是权威的"本片段播完"（keep-open 下通常收不到，
                        // 计时器会兜住），两条路统一走 markSteinSegmentEnded
                        pageRoot.markSteinSegmentEnded()
                    }
                    onPlayingChanged: {
                        pageRoot.isPlaying = playing
                        // 从暂停恢复：撤销进度条的"已播完"钳制。
                        // 真正的播完不会自己恢复播放，所以这里清掉只可能是
                        // "用户暂停在结尾附近"被误判过，或者又拖回去重看
                        if (playing && pageRoot._mediaEnded
                                && mpvPlayer.position < mpvPlayer.duration - 200) {
                            pageRoot._mediaEnded = false
                            pageRoot._mediaLastPos = -1
                            pageRoot._mediaStallTicks = 0
                        }
                        // 播放期间阻止系统息屏/自动睡眠（暂停、结束、关闭都会走到
                        // playing=false，从而自动释放）
                        App.setScreenWakeLock(playing, "video")
                        // 开始播放时把 Windows 音频会话的显示名/图标改回客户端自己
                        //（mpv 会把它写成 media-title，DASH 下就是一串音频流 URL）
                        if (playing) App.fixAudioSessionIdentity()
                        // 被上层牌压住时（用户主页 / 搜索页在上），无论从哪条路径
                        // 起播都要立刻压回去。pushCover 若发生在视频还没加载出来的
                        // 时候，suspendPlayback 会因 hasVideo=false 提前返回，等真正
                        // 起播时就没人管了 —— 表现是被盖住却一直有声音。
                        if (playing && pageRoot._coverDepth > 0) {
                            pageRoot._suspendedByHost = true
                            mpvPlayer.pause()
                        }
                        if (videoDanmakuOverlay) {
                            if (playing) videoDanmakuOverlay.resume()
                            else videoDanmakuOverlay.pause()
                        }
                        // 暂停时立即上报一次当前进度；恢复播放时重启心跳
                        if (!playing && Login.isLoggedIn && pageRoot.aid !== "" && pageRoot.cid !== "" && mpvPlayer.duration > 0) {
                            heartbeatTimer.stop()
                            var progress = Math.floor(mpvPlayer.position / 1000)
                            if (progress > 0 && progress !== pageRoot._lastReportedProgress) {
                                doReportHistory(progress, false)
                            }
                        } else if (playing && Login.isLoggedIn && pageRoot.aid !== "" && pageRoot.cid !== "") {
                            heartbeatTimer.start()
                        }
                    }
                    onErrorOccurred: {
                        console.warn("[MpvObject] error:", error)
                        // 网络或加载相关错误自动重试
                        var errStr = (error || "").toLowerCase()
                        var isLoadError = errStr.indexOf("loading failed") >= 0
                                        || errStr.indexOf("unable to open") >= 0
                                        || errStr.indexOf("timeout") >= 0
                                        || errStr.indexOf("network") >= 0
                                        || errStr.indexOf("connection") >= 0
                                        || errStr.indexOf("tls") >= 0
                        if (isLoadError && !pageRoot.wasClosed && !pageRoot._retryingPlayback) {
                            // 加载失败 = 一个字节都没拿到：记进 CDN 健康表，
                            // 下次打开视频直接跳过这条线路
                            firstFrameWatchdog.stop()
                            pageRoot.cdnReportResult(pageRoot._cdnHostInUse, false, 0)
                            pageRoot.playbackRetryCount += 1
                            if (pageRoot.playbackRetryCount <= 5) {
                                // 保存当前位置，重试恢复
                                var pos = mpvPlayer.position
                                pageRoot._savedPositionBeforeRetry = (pos && pos > 0) ? pos : pageRoot._pendingSeek
                                pageRoot._retryingPlayback = true
                                console.warn("[MpvObject] playback error, retry", pageRoot.playbackRetryCount, "/ 5 after 2s, pos:", pageRoot._savedPositionBeforeRetry)
                                playbackRetryTimer.start()
                            } else {
                                pageRoot.loadFailed = true
                                console.warn("[MpvObject] playback failed after 5 retries, giving up")
                            }
                        }
                    }
                    onHasVideoChanged: {
                        if (hasVideo) {
                            videoInfoTimer.restart()
                        }
                    }
                    onAudioLost: pageRoot.handleAudioLost()
                    onFileLoaded: {
                        // 首帧已出：停掉首帧看门狗，并把这条 CDN 记为"可用"
                        pageRoot._firstFrameSeen = true
                        firstFrameWatchdog.stop()
                        pageRoot.cdnReportResult(pageRoot._cdnHostInUse, true, 1)
                        // 文件加载成功后重置播放级重试状态
                        if (pageRoot._retryingPlayback) {
                            pageRoot._retryingPlayback = false
                            pageRoot.playbackRetryCount = 0
                        }
                        // 文件加载后延迟读取视频信息（覆盖首次加载和切换流两种场景）
                        videoInfoTimer.restart()
                        if (pageRoot._pendingSeek > 0) {
                            pendingSeekTimer.restart()
                        }
                        // ★ 弹幕请求改从这里开始计 1s 延迟（fileLoaded = 首帧解码完成，画面已出），
                        //   避开首帧解码 + 历史进度 seek + 评论解析抢占 CPU 的峰值时间段
                        if (pageRoot._pendingDanmakuCid !== "") {
                            danmakuDelayTimer.restart()
                        }
                        // 空降助手片段查询：与弹幕同窗口触发（一次轻量 JSON GET），
                        // 同一 bvid:cid 只查一次；番剧假 bvid（bangumi_ 前缀）不查。
                        // 查询与 sponsorEnabled 无关——色带展示与开关解耦，
                        // 用户中途开开关时无需重新加载视频
                        var sponsorKey = pageRoot.bvid + ":" + pageRoot.cid
                        if (SponsorBlockManager.available
                                && pageRoot.bvid.indexOf("BV") === 0
                                && pageRoot._sponsorFetchedKey !== sponsorKey) {
                            pageRoot._sponsorFetchedKey = sponsorKey
                            SponsorBlockManager.getSegments(
                                        pageRoot.bvid, pageRoot.cid,
                                        mpvPlayer.duration > 0 ? mpvPlayer.duration / 1000
                                                               : pageRoot.videoDuration)
                        }
                    }
                    Timer {
                        id: videoInfoTimer
                        interval: 300
                        repeat: false
                        onTriggered: {
                            if (!mpvPlayer.hasVideo) return
                            var info = mpvPlayer.getVideoInfo()
                            pageRoot.actualWidth = info["width"] || 0
                            pageRoot.actualHeight = info["height"] || 0
                            pageRoot.actualVideoCodec = info["videoCodec"] || ""
                            pageRoot.actualVideoFormat = info["videoFormat"] || ""
                            pageRoot.actualContainerFormat = info["containerFormat"] || ""
                            pageRoot.actualFps = info["fps"] || 0
                            pageRoot.actualVideoBitrate = info["videoBitrate"] || 0
                            pageRoot.actualAudioBitrate = info["audioBitrate"] || 0
                            pageRoot.actualAudioCodec = info["audioCodec"] || ""
                            pageRoot.actualHwdec = info["hwdec"] || ""
                            pageRoot.actualPixelFormat = info["pixelFormat"] || ""
                            pageRoot.actualPath = info["path"] || ""
                        }
                    }
                    Timer {
                        id: pendingSeekTimer
                        // 历史进度恢复 seek 延迟：比默认的 500ms 再长 300ms，
                        // 让解码器先渲染出首帧，避免"立刻 seek"与首帧解码/弹幕解析/评论加载
                        // 同时抢占 CPU/GPU 造成"画面顿一下"的感觉
                        interval: 800
                        repeat: false
                        onTriggered: {
                            if (pageRoot._pendingSeek > 0) {
                                var seekMs = pageRoot._pendingSeek
                                var maxMs = mpvPlayer.duration > 0 ? mpvPlayer.duration : (pageRoot.videoDuration > 0 ? pageRoot.videoDuration * 1000 : 0)
                                if (maxMs > 0 && seekMs >= maxMs) {
                                    seekMs = Math.max(0, maxMs - 3000)
                                }
                                pageRoot.doSeek(seekMs)
                                mpvPlayer.play()
                                // 空降让路：抬高护栏到恢复位置 +1.5s，避免恢复瞬间
                                // （若历史位置恰落在标注片段内）被空降跳过立即覆盖
                                pageRoot._sponsorSkipGuardMs = Math.max(pageRoot._sponsorSkipGuardMs,
                                                                        seekMs + 1500)
                                pageRoot._pendingSeek = 0
                                pageRoot._historyRestored = true
                            }
                        }
                    }
                    // 弹幕延迟计时器：fileLoaded 后 1 秒再请求弹幕，
                    //   避免弹幕 XML 下载 + 解析（3000 条）和首帧解码/历史 seek 同时占满 CPU 造成播放画面"顿一下"
                    Timer {
                        id: danmakuDelayTimer
                        interval: 1000
                        repeat: false
                        onTriggered: {
                            if (pageRoot._pendingDanmakuCid === "") return
                            var targetCid = pageRoot._pendingDanmakuCid
                            // 如果用户在 1s 内快速切集导致 CID 已经变化，跳过旧请求
                            if (targetCid !== pageRoot.cid) {
                                pageRoot._pendingDanmakuCid = ""
                                return
                            }
                            requestDanmakuSafe(targetCid)
                            pageRoot._pendingDanmakuCid = ""
                        }
                    }
                    onPositionChanged: {
                        // 播放超过 5 秒后上报一次历史记录，确保官方客户端能生成观看历史
                        if (!pageRoot.historyReported && pageRoot.aid !== "" && pageRoot.cid !== "" && position >= 5000) {
                            pageRoot.historyReported = true
                            if (Login.isLoggedIn) {
                                var progress = Math.floor(position / 1000)
                                doReportHistory(progress, false)
                            }
                        }
                        // 空降助手：进入标注片段则跳到片段结尾。护栏 _sponsorSkipGuardMs
                        // 抑制 seek 生效前（position 仍报旧值）的重复触发；手动 seek 回
                        // 片段内仍会再次跳过（与官方网页端行为一致）。
                        // _pendingSeek > 0 = 历史进度恢复（或切清晰度/重试的位置恢复）
                        // 尚未执行：期间不抢跳（如片头恰饭片段会把进度先拉到片段尾，
                        // 覆盖/打乱随后的历史恢复 seek，表现为"恢复失效"）
                        if (pageRoot.sponsorEnabled && pageRoot.sponsorSegments.length > 0
                                && position > 0 && position >= pageRoot._sponsorSkipGuardMs
                                && pageRoot._pendingSeek === 0) {
                            var sponsorPosSec = position / 1000
                            for (var ssi = 0; ssi < pageRoot.sponsorSegments.length; ssi++) {
                                var sseg = pageRoot.sponsorSegments[ssi]
                                // 菜单里取消勾选的类别只画色带、不自动跳过
                                if (!pageRoot.sponsorCategorySkippable(sseg.category))
                                    continue
                                if (sponsorPosSec >= sseg.start && sponsorPosSec < sseg.end - 0.5) {
                                    pageRoot._sponsorSkipGuardMs = position + 1500
                                    pageRoot.doSeek(sseg.end * 1000)
                                    pageRoot.showSponsorSkip(sseg)
                                    SponsorBlockManager.reportViewed(sseg.uuid)
                                    break
                                }
                            }
                        }
                    }
                }

                // 圆角修复（两层配合，缺一不可）：
                // 视频帧 renderRect 按宽高比缩放，与容器边缘重合时（开场
                // video-params 未到先按全尺寸渲染、或缩放窗口穿过视频宽高比
                // 交点），方形视频角会盖住容器的圆角缺口，露出直角。
                // (a) 填补层：反转遮罩只把"圆弧之外"的缺口区域填成页面背景色，
                //     外轮廓恢复圆弧。颜色必须与 pageRoot 严格同源
                //     （FluTheme.backgroundColor），纯色双主题 + CircularReveal
                //     切换下无缝。
                // (b) 描边层：沿圆弧内侧 3px 的灰色描边（普通 Rectangle
                //     border，零 shader 开销）。注意描边必须"沿弧"而非
                //     "沿外接矩形"：沿外接矩形的环带外缘是直角，加粗只会
                //     把直角描得更大，永远出不了圆角。
                Item {
                    id: cornerFix
                    anchors.fill: parent
                    z: 10

                    // (a) 直角填补（页面背景色，恢复圆角轮廓）。
                    // mask 与容器几何严格一致，textureSize 必须与
                    // sourceItem 几何一致（否则 MultiEffect 拉伸采样会
                    // 产生方向性偏移 → 对角性外露）。纹理按 2x DPR
                    // 分配抗锯齿
                    Item {
                        anchors.fill: parent
                        layer.enabled: true
                        layer.samples: 4
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskInverted: true
                            maskSource: ShaderEffectSource {
                                sourceItem: Rectangle {
                                    width: Math.max(1, cornerFix.width)
                                    height: Math.max(1, cornerFix.height)
                                    radius: videoContainer.radius
                                    color: "black"
                                }
                                textureSize: Qt.size(Math.max(1, cornerFix.width * Screen.devicePixelRatio * 2),
                                                     Math.max(1, cornerFix.height * Screen.devicePixelRatio * 2))
                                hideSource: true
                                live: true
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            color: FluTheme.backgroundColor
                        }
                    }
                }

                // (b) 播放区圆角描边：圆角矩形 anchors 绑定 videoContainer
                // 自动跟随其位置尺寸。描边颜色与页面背景同色（白天纯白、
                // 黑夜纯黑、不透明），视觉上"隐形"——只在视频直角凸出
                // 圆弧时将其盖住，恢复圆角轮廓
                Rectangle {
                    anchors.fill: videoContainer
                    anchors.margins: -1
                    z: 10
                    radius: videoContainer.radius
                    color: "transparent"
                    border.width: 3
                    border.color: FluTheme.dark ? Qt.rgba(0, 0, 0, 1.0) : Qt.rgba(1, 1, 1, 1.0)
                }

                // 空降助手跳过提示：自动跳过时短暂浮现于视频区顶部中央
                Rectangle {
                    id: sponsorSkipBar
                    property string skipText: ""
                    visible: false
                    z: 90
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: 16
                    width: skipLabel.implicitWidth + 28
                    height: skipLabel.implicitHeight + 14
                    radius: 6
                    color: "#CC202020"

                    FluText {
                        id: skipLabel
                        anchors.centerIn: parent
                        text: parent.skipText
                        font: FluTextStyle.Body
                        color: "#FFFFFF"
                    }

                    Timer {
                        id: sponsorSkipHideTimer
                        interval: 2500
                        repeat: false
                        onTriggered: sponsorSkipBar.visible = false
                    }
                }

                // 视频信息浮层
                Rectangle {
                    id: videoInfoPanel
                    anchors.right: parent.right
                    anchors.top: parent.top
                    // topMargin 56 = 顶部控制栏 48 + 8 间距：右上角挂着设置键，
                    // 面板若还贴着顶边（原 12）会盖住它（面板 z=100 在上层），
                    // 而且面板本身关不掉
                    anchors.rightMargin: Theme.spacingMedium
                    anchors.topMargin: 56
                    width: infoColumn.implicitWidth + 24
                    height: infoColumn.implicitHeight + 24
                    color: "#E6000000"
                    radius: 6
                    visible: pageRoot.showVideoInfo
                    z: 100

                    Column {
                        id: infoColumn
                        anchors.centerIn: parent
                        spacing: 6

                        FluText {
                            text: "实际播放信息"
                            font: FluTextStyle.BodyStrong
                            color: "#FFFFFF"
                        }

                        Rectangle {
                            width: infoColumn.implicitWidth
                            height: 1
                            color: "#444444"
                        }

                        FluText {
                            text: "清晰度: " + (pageRoot.currentQuality || "未知")
                            font: FluTextStyle.Caption
                            color: "#FFD700"
                        }

                        FluText {
                            text: "分辨率: " + pageRoot.actualWidth + " x " + pageRoot.actualHeight
                            font: FluTextStyle.Caption
                            color: "#FFFFFF"
                            visible: pageRoot.actualWidth > 0
                        }

                        FluText {
                            text: "视频编码: " + (pageRoot.actualVideoCodec || "未知")
                            font: FluTextStyle.Caption
                            color: "#FFFFFF"
                        }

                        // 实际解码路径：硬解后端 + 解码后的像素格式（软解时显示 CPU）
                        FluText {
                            text: "解码方式: " + pageRoot.decodeSummary()
                            font: FluTextStyle.Caption
                            color: "#FFFFFF"
                            visible: pageRoot.actualHwdec !== ""
                        }

                        FluText {
                            text: "视频格式: " + (pageRoot.actualVideoFormat || "未知")
                            font: FluTextStyle.Caption
                            color: "#FFFFFF"
                        }

                        FluText {
                            text: "容器格式: " + (pageRoot.actualContainerFormat || "未知")
                            font: FluTextStyle.Caption
                            color: "#FFFFFF"
                        }

                        FluText {
                            text: "帧率: " + (pageRoot.actualFps > 0 ? pageRoot.actualFps.toFixed(2) + " fps" : "未知")
                            font: FluTextStyle.Caption
                            color: "#FFFFFF"
                        }

                        FluText {
                            text: "视频码率: " + (pageRoot.actualVideoBitrate > 0 ? Math.round(pageRoot.actualVideoBitrate) + " kbps" : "未知")
                            font: FluTextStyle.Caption
                            color: "#FFFFFF"
                        }

                        FluText {
                            text: "音频编码: " + (pageRoot.actualAudioCodec || "未知")
                            font: FluTextStyle.Caption
                            color: "#FFFFFF"
                        }

                        FluText {
                            text: "音频码率: " + (pageRoot.actualAudioBitrate > 0 ? Math.round(pageRoot.actualAudioBitrate) + " kbps" : "未知")
                            font: FluTextStyle.Caption
                            color: "#FFFFFF"
                        }

                        Rectangle {
                            width: infoColumn.implicitWidth
                            height: 1
                            color: "#444444"
                        }

                        FluText {
                            text: "流地址:"
                            font: FluTextStyle.Caption
                            color: "#AAAAAA"
                        }

                        FluText {
                            width: 320
                            text: pageRoot.actualPath
                            font: FluTextStyle.Caption
                            color: "#888888"
                            wrapMode: Text.WrapAnywhere
                            maximumLineCount: 3
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.NoButton
                        hoverEnabled: true
                        onPositionChanged: pageRoot.playerMouseActivity()
                    }
                }

                DanmakuOverlay {
                    id: videoDanmakuOverlay
                    anchors.fill: parent
                    visible: pageRoot.danmakuEnabled
                    danmakuEnabled: pageRoot.danmakuEnabled
                    opacityValue: pageRoot.danmakuOpacity
                    fontSizeScale: pageRoot.danmakuSize
                    outlineStyle: pageRoot.danmakuOutlineStyle
                    speedScale: pageRoot._danmakuSpeedScale(pageRoot.danmakuSpeedIndex) * pageRoot.playbackSpeed
                    displayAreaRatio: [0.25, 0.5, 0.75, 1.0][pageRoot.danmakuRangeIndex] || 1.0
                    areaOffsetRatio: 0.0


                }

                VideoDanmakuManager {
                    id: videoDanmakuManager
                    onDanmakuListReady: function(list) {
                        pageRoot.onVideoDanmakuLoaded(list)
                    }
                    onErrorOccurred: function(error) {
                        console.warn("[VideoPlayerPage] video danmaku error:", error)
                    }
                }

                // 视频封面（作为未真正播放时的占位）
                AppImage {
                    anchors.fill: parent
                    source: GlobalState.fixImageUrl(pageRoot.cover,
                                                    videoContainer.width * Screen.devicePixelRatio,
                                                    videoContainer.height * Screen.devicePixelRatio,
                                                    true)
                    fillMode: Image.PreserveAspectCrop
                    visible: !mpvPlayer.hasVideo && pageRoot.cover !== ""
                    asynchronous: true
                    cache: false
                    sourceSize: Qt.size(videoContainer.width * Screen.devicePixelRatio,
                                        videoContainer.height * Screen.devicePixelRatio)
                }

                // 播放区鼠标跟踪：移动恢复指针，静止3秒自动隐藏；点击切换控制栏
                MouseArea {
                    id: playerHoverArea
                    anchors.fill: parent
                    z: -1
                    hoverEnabled: true
                    onPositionChanged: pageRoot.playerMouseActivity()
                    // 鼠标离开播放区（到右侧面板等）：恢复指针、停指针计时，
                    // 但保留控制栏的自动隐藏（触发时只隐藏控制栏，不藏播放区外指针）
                    onExited: {
                        pageRoot.cursorHidden = false
                        hideCursorTimer.stop()
                        hideControlsTimer.restart()
                    }
                    onClicked: {
                        closePopups()
                        if (pageRoot.controlsVisible) {
                            pageRoot.controlsVisible = false
                            hideControlsTimer.stop()
                            hideCursorTimer.restart()
                        } else {
                            pageRoot.controlsVisible = true
                            pageRoot.cursorHidden = false
                            hideControlsTimer.restart()
                            hideCursorTimer.restart()
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    width: parent.width
                    spacing: 12
                    visible: mpvPlayer.source !== "" && !mpvPlayer.hasVideo && !pageRoot.loadFailed

                    FluText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "视频加载中..."
                        font: FluTextStyle.Body
                        color: "#80FFFFFF"
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    color: "#CC000000"
                    visible: pageRoot.loadFailed
                    z: 100

                    Column {
                        anchors.centerIn: parent
                        spacing: 12
                        width: parent.width

                        FluIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            iconSource: FluentIcons.Sync
                            iconSize: 48
                            color: "#FFFFFF"
                        }

                        FluText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "内容加载失败"
                            font: FluTextStyle.Subtitle
                            color: "#FFFFFF"
                        }

                        FluText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: pageRoot.loadErrorMsg || "请检查网络后重试"
                            font: FluTextStyle.Caption
                            color: "#80FFFFFF"
                            wrapMode: Text.Wrap
                            width: parent.width * 0.7
                            horizontalAlignment: Text.AlignHCenter
                        }

                        FluButton {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "重新加载"
                            onClicked: {
                                pageRoot.loadFailed = false
                                pageRoot.loadRetryCount = 0
                                pageRoot.loadErrorMsg = ""
                                pageRoot.loadData()
                            }
                        }
                    }
                }

                Column {
                    anchors.centerIn: parent
                    width: parent.width
                    spacing: 12
                    visible: mpvPlayer.source === "" && !mpvPlayer.hasVideo && pageRoot.cover === "" && !pageRoot.loadFailed

                    FluIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        iconSource: FluentIcons.Play
                        iconSize: 64
                        color: "#FFFFFF"
                    }

                    FluText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "点击开始播放"
                        font: FluTextStyle.Body
                        color: "#80FFFFFF"
                    }
                }

                // ---- 底部常驻 mini 进度条 ----
                // 控制栏隐藏期间显示的无滑块进度细条：底轨 + 已播放填充 +
                // 空降色块 + 章节刻度线。纯视觉层（enabled: false 不收鼠标），
                // 不与控制栏唤起逻辑竞争；控制栏可见时让位淡出。
                // 左右内缩 6px = 容器圆角半径：细条从圆弧与底边交点起画，
                // 两端圆角完整可见，避免细条把底部圆角盖成直角
                Rectangle {
                    id: miniProgressBar
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    height: 3
                    z: 50
                    color: "transparent"    // 容器默认白色，会在底轨圆角外的
                                            // 四角露出白边，必须显式透明
                    enabled: false          // 鼠标事件穿透到播放区（点击/双击等）
                    opacity: (pageRoot.miniProgressEnabled
                              && !pageRoot.controlsVisible
                              && mpvPlayer.source !== ""
                              && mpvPlayer.duration > 0) ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                    }

                    // 底轨：与主进度条轨道同款灰（主题区分明暗）；
                    // radius = 高度一半 → 两端半圆（胶囊形），与主进度条一致
                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: FluTheme.dark ? Qt.rgba(162/255,162/255,162/255,1)
                                             : Qt.rgba(138/255,138/255,138/255,1)
                    }

                    // 已播放填充：两端半圆（宽度 < 高度时 Qt 自动收窄圆角）
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: mpvPlayer.duration > 0
                               ? parent.width * (mpvPlayer.position / mpvPlayer.duration)
                               : 0
                        radius: height / 2
                        color: FluTheme.primaryColor
                    }

                    // 空降助手色块：两端半圆，与主进度条色带一致
                    Repeater {
                        model: pageRoot.sponsorSegments
                        Rectangle {
                            x: (modelData.start * 1000 / mpvPlayer.duration) * parent.width
                            width: Math.max(2, (modelData.end - modelData.start) * 1000
                                             / mpvPlayer.duration * parent.width)
                            y: 0
                            height: parent.height
                            radius: height / 2
                            color: pageRoot.sponsorCategoryColor(modelData.category)
                            // 极深色带（如黑屏填充 #222222）在深色轨道上会"隐身"，
                            // 用 1px 半透明白描边保证可辨
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, 0.25)
                            visible: modelData.end > modelData.start
                                     && mpvPlayer.duration > 0
                        }
                    }

                    // 章节刻度线：上下各突出 1px，保证 3px 轨道上可见
                    Repeater {
                        model: pageRoot.viewPoints
                        Rectangle {
                            visible: modelData.from > 0 && mpvPlayer.duration > 0
                            x: (modelData.from * 1000 / mpvPlayer.duration) * parent.width - width / 2
                            y: -1
                            width: 1
                            height: parent.height + 2
                            color: "#B3FFFFFF"
                        }
                    }
                }

                // ---- 顶部渐变阴影（与直播页同款）+ 左上角章节选择 ----
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: 48
                    radius: 6
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#CC000000" }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                    opacity: pageRoot.controlsVisible ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.animationFast
                            easing.type: Easing.OutCubic
                        }
                    }
                    // 顶部栏常驻，阴影只是按钮的背景，始终显示：
                    // 右上角 2026-10-29 起只留一个设置键（字幕/编解码/播放信息/
                    // 弹幕设置都收进设置抽屉），与有无章节/字幕无关，所以不再
                    // 按 viewPoints/subtitleTracks 条件隐藏整条阴影

                    // 顶部渐变阴影+章节键悬停检测（被动监听，不与章节键
                    // 抢事件）：悬停期间控制栏与鼠标指针不进入自动隐藏
                    HoverHandler { id: topShadowHover }

                    // 章节选择菜单（样式与控制栏清晰度菜单一致）。
                    // enabled 门控：阴影 opacity 0 时菜单不可点击（opacity 不拦截输入）
                    FluMenuBar {
                        id: chapterMenuBar
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spacingMedium
                        anchors.top: parent.top
                        // 上间距取与左边距相同的值：按钮在渐变条里垂直居中偏上，
                        // 之前 2px 显得贴着顶边
                        anchors.topMargin: Theme.spacingMedium
                        enabled: pageRoot.controlsVisible
                        // 无章节时整个隐藏（不是 disable）：FluMenuBar 占宽度，
                        // 只是 disable 会把位置留给一个点不动的空按钮
                        visible: pageRoot.viewPoints.length > 0
                        delegate: FluMenuBarItem {
    id: mbItem
    textColor: "#FFFFFF"
    // 覆写背景：原版悬停色 FluTheme.itemHoverColor（6% 白）在黑色
    // 控制栏上不可见，改为与 FluIconButton 一致的 15%/25% 白。
    // 注意：原组件内部的 control id 外部不可见，须用自身 id 引用
    background: Rectangle {
        implicitWidth: 30
        implicitHeight: 30
        radius: 3
        color: mbItem.pressed ? "#40FFFFFF"
                              : (mbItem.highlighted ? "#26FFFFFF" : "transparent")
    }
}
                        FluMenu {
                            id: chapterMenu
                            // 标题超长截断：上限 = 播放器宽 - 边距/预留，靠 elide 无法
                            // 作用于 FluMenu title（纯文本属性），改为字符数截断
                            title: pageRoot.currentChapterIndex >= 0
                                   ? pageRoot.chapterTitleAt(pageRoot.currentChapterIndex)
                                   : "章节"
                            onAboutToShow: closePopups()
                            width: 360
                            Repeater {
                                model: pageRoot.viewPoints
                                FluMenuItem {
                                    // FluMenuItem 文本不裁剪，长标题需手动截断防溢出菜单
                                    text: {
                                        var t = modelData.title
                                        if (t.length > 24) t = t.substring(0, 23) + "…"
                                        return pageRoot.formatDuration(Math.floor(modelData.from)) + "  " + t
                                    }
                                    onTriggered: {
                                        pageRoot.doSeek(modelData.from * 1000)
                                    }
                                }
                            }
                        }
                    }

                    // 顶部右侧设置键（2026-10-29）：
                    // 字幕 / 编解码 / 视频信息 / 弹幕设置四个入口原先分散在顶部与
                    // 底部两处，现在合并成一个设置键（顶替原播放信息键的位置），
                    // 点开为右侧设置抽屉，控制栏上不再单独占位
                    FluIconButton {
                        id: settingsBtn
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spacingMedium
                        anchors.top: parent.top
                        // 与右边距取同一个值，和左侧章节键保持同一水平线
                        anchors.topMargin: Theme.spacingMedium
                        enabled: pageRoot.controlsVisible
                        iconSource: FluentIcons.Settings
                        iconSize: 16
                        iconColor: "#FFFFFF"
                        hoverColor: "#26FFFFFF"
                        pressedColor: "#40FFFFFF"
                        onClicked: pageRoot.openSettingsSheet()
                    }
                }

                // 互动视频分支选项：片段播完时浮在控制栏上方，选项多时自动换行。
                // 高度比控制栏高，不遮挡播放/进度等操作
                Rectangle {
                    id: steinChoiceBar
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 130          // 控制栏 118 + 12
                    width: Math.min(parent.width - 48, 560)
                    height: steinColumn.implicitHeight + 28
                    radius: 8
                    color: FluTheme.dark ? Qt.rgba(32 / 255, 32 / 255, 32 / 255, 0.92)
                                         : Qt.rgba(1, 1, 1, 0.96)
                    border.width: 1
                    border.color: FluTheme.dividerColor
                    visible: pageRoot.steinOptionsVisible
                             && pageRoot.steinCurrentChoices.length > 0
                    z: 40

                    FluShadow { radius: 8 }

                    Column {
                        id: steinColumn
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 24
                        spacing: 10

                        FluText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "请选择后续剧情"
                            font: FluTextStyle.Caption
                            color: FluTheme.fontSecondaryColor
                        }

                        Flow {
                            id: steinFlow
                            width: steinColumn.width
                            spacing: 10

                            Repeater {
                                model: pageRoot.steinCurrentChoices

                                delegate: Rectangle {
                                    width: choiceLabel.width + 32
                                    height: 36
                                    radius: 18
                                    color: choiceMouse.containsMouse
                                           ? (FluTheme.dark ? "#3D3D3D" : "#E8E8E8")
                                           : (FluTheme.dark ? "#2E2E2E" : "#F2F2F2")
                                    border.width: 1
                                    border.color: FluTheme.dividerColor

                                    FluText {
                                        id: choiceLabel
                                        anchors.centerIn: parent
                                        width: Math.min(implicitWidth, 440)
                                        text: modelData.option || ""
                                        font: FluTextStyle.Body
                                        elide: Text.ElideRight
                                        color: FluTheme.fontPrimaryColor
                                    }

                                    MouseArea {
                                        id: choiceMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.ArrowCursor
                                        onClicked: pageRoot.selectSteinChoice(modelData)
                                    }
                                }
                            }
                        }
                    }
                }

                // 播放控制栏
                // radius 使底部两角为圆角（与 videoContainer 圆角一致）；
                // 顶部两角处于渐变透明区（0~55% 全透明），圆角裁切不可见，
                // 视觉上等效"仅底部圆角"
                Rectangle {
                    id: controlBar
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 118
                    radius: 6
                    visible: pageRoot.controlsVisible
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.4; color: "transparent" }
                        GradientStop { position: 0.75; color: "#80000000" }
                        GradientStop { position: 1.0; color: "#CC000000" }
                    }

                    // 控制栏区域悬停检测（HoverHandler 为被动监听，不与
                    // 子控件 MouseArea 抢事件）：悬停期间不触发自动隐藏
                    HoverHandler { id: controlBarHover }

                    ColumnLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 78
                        anchors.margins: 8
                        spacing: 4

                        // 第一行：进度条（含章节刻度线与悬浮章节气泡）
                        Item {
                            id: progressWrap
                            Layout.fillWidth: true
                            implicitHeight: progressSlider.implicitHeight

                            FluSlider {
                                id: progressSlider
                                anchors.left: parent.left
                                anchors.right: parent.right
                                from: 0
                                to: mpvPlayer.duration > 0 ? mpvPlayer.duration : (pageRoot.videoDuration > 0 ? pageRoot.videoDuration * 1000 : 1)
                                // 锁定期间（_seekDisplayMs >= 0）显示点击/拖动的目标位置，
                                // 否则跟随真实播放位置。避免 seek 生效前被旧 position 拽回、
                                // 表现为"滑块在点击处和原位之间来回闪"。
                                value: pageRoot.displayPositionMs
                                text: pageRoot.formatDuration(Math.floor(value / 1000))
                                // 拖动中**不能**每次移动都 seek：DASH 是两条 HTTP
                                // 流，每次 seek 都要中断 demuxer 重新定位并等网络，
                                // 拖 100 像素就是 100 次排队。网络稍抖就把 core 堵死，
                                // 表现为"进度条卡住、再拖也没反应"（2026-10-30 日志：
                                // 22:39:32 起 28 秒空白，期间 seek 只能排 cascade）。
                                // 改为防抖：拖动中只更新显示，停手 180ms 后才发一次。
                                onMoved: {
                                    pageRoot._seekPendingMs = value
                                    pageRoot._seekDisplayMs = value   // 锁住显示，别被旧 position 拽回
                                    seekDisplayRelease.ticks = 0
                                    seekDebounce.restart()
                                }

                                // 覆写背景：复刻 FluSlider 原样式（灰底槽 + 主题色
                                // 已播放条）+ 章节刻度层。无章节时刻度层空转，
                                // 视觉与原版逐像素一致。注：原实现的内部 id
                                // control 在外部作用域不可见，此处用 progressSlider
                                background: Item {
                                    x: progressSlider.leftPadding + (progressSlider.horizontal ? 0 : (progressSlider.availableWidth - width) / 2)
                                    y: progressSlider.topPadding + (progressSlider.horizontal ? (progressSlider.availableHeight - height) / 2 : 0)
                                    implicitWidth: progressSlider.horizontal ? 180 : 6
                                    implicitHeight: progressSlider.horizontal ? 6 : 180
                                    width: progressSlider.horizontal ? progressSlider.availableWidth : implicitWidth
                                    height: progressSlider.horizontal ? implicitHeight : progressSlider.availableHeight

                                    Rectangle {
                                        anchors.fill: parent
                                        anchors.margins: 1
                                        radius: 2
                                        color: FluTheme.dark ? Qt.rgba(162/255,162/255,162/255,1) : Qt.rgba(138/255,138/255,138/255,1)
                                    }
                                    Rectangle {
                                        y: progressSlider.horizontal ? 0 : progressSlider.visualPosition * parent.height
                                        width: progressSlider.horizontal ? progressSlider.position * parent.width : 6
                                        height: progressSlider.horizontal ? 6 : progressSlider.position * parent.height
                                        radius: 3
                                        color: FluTheme.primaryColor
                                    }

                                    // 空降助手色带：社区标注片段（恰饭/片头/片尾…）。
                                    // 纯视觉层——slider background 不参与鼠标交互，
                                    // 点击/拖动/悬浮逻辑不受影响；画在已播放填充之上、
                                    // 章节刻度线之下（细线压色带，表达章节边界穿片段）
                                    Repeater {
                                        model: pageRoot.sponsorSegments
                                        Rectangle {
                                            visible: modelData.end > modelData.start
                                                     && progressSlider.to > 0
                                            x: (modelData.start * 1000 / progressSlider.to) * parent.width
                                            width: Math.max(2, (modelData.end - modelData.start) * 1000
                                                             / progressSlider.to * parent.width)
                                            y: 0
                                            height: parent.height
                                            radius: 2
                                            opacity: 0.85
                                            color: pageRoot.sponsorCategoryColor(modelData.category)
                                            // 同迷你进度条：深色带加 1px 描边，避免在深色轨道上看不见
                                            border.width: 1
                                            border.color: Qt.rgba(1, 1, 1, 0.25)
                                        }
                                    }

                                    // 章节刻度线：每章起点一根，颜色区分已/未播放
                                    Repeater {
                                        model: pageRoot.viewPoints
                                        Rectangle {
                                            // 起点为 0 的章节与进度条左端重合，跳过
                                            visible: modelData.from > 0
                                            x: (modelData.from * 1000 / progressSlider.to) * parent.width - width / 2
                                            y: -3
                                            width: 2
                                            height: 12
                                            radius: 1
                                            color: (modelData.from * 1000 <= progressSlider.value)
                                                   ? FluTheme.primaryColor
                                                   : (FluTheme.dark ? "#3A3A44" : "#FFFFFF")
                                        }
                                    }
                                }
                            }

                            // 悬浮章节气泡：鼠标划过进度条任意位置显示命中章节；
                            // 命中空降助手标注片段时追加片段标注（如"恰饭 1:30-2:30"），
                            // 无章节的视频独立显示片段标注。
                            // HoverHandler 被动监听（不与 slider 的手柄 hover/tooltip
                            // 抢事件，与控制栏悬停检测同一模式）
                            HoverHandler {
                                id: chapterHover
                                enabled: pageRoot.viewPoints.length > 0
                                         || pageRoot.sponsorSegments.length > 0
                            }

                            Rectangle {
                                id: chapterTip
                                visible: chapterHover.hovered
                                         && (pageRoot.viewPoints.length > 0
                                             || chapterTip.hitSegment !== null)
                                property int hitIndex: {
                                    var ratio = chapterHover.point.position.x / Math.max(1, progressWrap.width)
                                    var pos = ratio * (progressSlider.to / 1000)
                                    for (var i = pageRoot.viewPoints.length - 1; i >= 0; i--) {
                                        if (pos >= pageRoot.viewPoints[i].from) return i
                                    }
                                    return 0
                                }
                                // 悬停位置命中的空降片段（null = 未命中）
                                property var hitSegment: {
                                    var ratio = chapterHover.point.position.x / Math.max(1, progressWrap.width)
                                    var pos = ratio * (progressSlider.to / 1000)
                                    for (var i = 0; i < pageRoot.sponsorSegments.length; i++) {
                                        var s = pageRoot.sponsorSegments[i]
                                        if (pos >= s.start && pos < s.end) return s
                                    }
                                    return null
                                }
                                x: Math.max(0, Math.min(chapterHover.point.position.x - width / 2,
                                                        progressWrap.width - width))
                                y: -chapterTip.height - 6
                                width: tipColumn.implicitWidth + 20
                                height: tipColumn.implicitHeight + 12
                                radius: 3
                                color: "#C8202020"

                                Column {
                                    id: tipColumn
                                    anchors.centerIn: parent
                                    spacing: 2
                                    FluText {
                                        // 标题行：章节名（有章节时）+ 片段标注（命中时追加）
                                        text: {
                                            var t = ""
                                            if (pageRoot.viewPoints.length > 0 && chapterTip.hitIndex >= 0) {
                                                t = (chapterTip.hitIndex + 1) + " · "
                                                    + pageRoot.viewPoints[chapterTip.hitIndex].title
                                            }
                                            if (chapterTip.hitSegment) {
                                                var s = chapterTip.hitSegment
                                                var label = pageRoot.sponsorCategoryName(s.category)
                                                            + " " + pageRoot.formatDuration(Math.floor(s.start))
                                                            + "-" + pageRoot.formatDuration(Math.floor(s.end))
                                                t = t === "" ? label : t + " 〔" + label + "〕"
                                            }
                                            return t
                                        }
                                        font: FluTextStyle.Body
                                        color: "#FFFFFF"
                                    }
                                    FluText {
                                        // 时间行：章节时间范围；无章节时片段时间已在标题行，隐藏
                                        text: pageRoot.viewPoints.length > 0 && chapterTip.hitIndex >= 0
                                              ? (pageRoot.formatDuration(Math.floor(pageRoot.viewPoints[chapterTip.hitIndex].from))
                                                 + " – " + pageRoot.formatDuration(Math.floor(pageRoot.viewPoints[chapterTip.hitIndex].to)))
                                              : ""
                                        font: FluTextStyle.Caption
                                        color: "#CCCCCC"
                                        visible: pageRoot.viewPoints.length > 0
                                    }
                                }
                            }
                        }

                        // 第二行：控制按钮
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            // 左侧：播放/暂停 + 时间
                            FluIconButton {
                                iconSource: pageRoot.isPlaying ? FluentIcons.Pause : FluentIcons.Play
                                iconSize: 18
                                iconColor: "#FFFFFF"
                                hoverColor: "#26FFFFFF"   // 15% 白：黑底上可见但不刺眼
                                pressedColor: "#40FFFFFF"
                                onClicked: {
                                    closePopups()
                                    if (mpvPlayer.playing) {
                                        mpvPlayer.pause()
                                    } else if (mpvPlayer.source !== "") {
                                        // 播放到末尾后点击播放，从头开始播放
                                        var duration = mpvPlayer.duration > 0 ? mpvPlayer.duration
                                                                                  : (pageRoot.videoDuration > 0 ? pageRoot.videoDuration * 1000 : 0)
                                        if (duration > 0 && mpvPlayer.position >= duration - 500) {
                                            pageRoot.doSeek(0)
                                        }
                                        mpvPlayer.play()
                                    }
                                }
                            }

                            FluText {
                                // 与滑块同源取显示位置：互动片段播完时数字也走到结尾，
                                // 不会出现"卡片已弹出、数字还差 1 秒"
                                text: (pageRoot.displayPositionMs > 0 ? pageRoot.formatDuration(Math.floor(pageRoot.displayPositionMs / 1000)) : "0:00")
                                      + " / " + (mpvPlayer.duration > 0 ? pageRoot.formatDuration(Math.floor(mpvPlayer.duration / 1000))
                                                : (pageRoot.videoDuration > 0 ? pageRoot.formatDuration(pageRoot.videoDuration) : "--:--"))
                                font: FluTextStyle.Caption
                                color: "#FFFFFF"
                                Layout.alignment: Qt.AlignVCenter
                            }

                            // ===== 弹幕输入框（与直播播放器同款深色定制样式）=====
                            // 文字保留：仅发送成功才 clear（见 onVideoDanmakuSendResult），
                            // 失焦/控制栏隐藏都不清空；输入中经 controlOverlayActive()
                            // 豁免自动隐藏。小窗模式（480px）空间不足，隐藏
                            FluTextBox {
                                id: danmakuInput
                                visible: !pageRoot.isMiniWindow
                                Layout.preferredWidth: 180
                                Layout.maximumWidth: 200
                                Layout.alignment: Qt.AlignVCenter
                                placeholderText: "发个弹幕见证当下"
                                font: FluTextStyle.Caption
                                iconSource: FluentIcons.Send   // 输入框内右侧发送提示（Enter 发送）
                                cleanEnabled: true             // 非空时自动显示清空键（组件内置）
                                maximumLength: 100             // B 站视频弹幕长度限制
                                normalColor: "white"
                                placeholderNormalColor: "#99FFFFFF"
                                placeholderFocusColor: "#99FFFFFF"
                                background: Rectangle {
                                    implicitHeight: 30
                                    radius: 4
                                    color: danmakuInput.activeFocus ? "#59000000" : "#40000000"
                                    border.width: 1
                                    border.color: danmakuInput.activeFocus
                                                   ? FluTheme.primaryColor : "#33FFFFFF"
                                }
                                onCommit: (text) => pageRoot.sendVideoDanmaku(text)
                                Keys.onPressed: (event) => {
                                    // 中文输入法组合期间回车是"上屏候选词"，
                                    // Qt 已处理，无需干预；Esc 交还焦点
                                    if (event.key === Qt.Key_Escape) {
                                        danmakuInput.focus = false
                                        event.accepted = true
                                    }
                                }

                                // 右侧"图标"那一小条只显示箭头光标。发送图标是普通
                                // FluIcon，不设光标，而它正下方就是 TextInput，光标会
                                // 一路继承成 I 型 —— 用户看到的就是"移到发送图标上还是工字"。
                                //
                                // 这里**不能**用 MouseArea 盖一层：MouseArea 即便
                                // acceptedButtons=NoButton 也会参与命中检测，同一片区域里
                                // 清除 ✕ 的 hover / 悬停高亮会被抢掉。只用一个 HoverHandler
                                // 报告进出，光标交给应用级 override，命中检测不受影响。
                                Item {
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    anchors.right: parent.right
                                    anchors.rightMargin: 4
                                    width: parent.iconSource > 0 ? 24 : 0

                                    HoverHandler {
                                        onHoveredChanged: App.setUiArrowCursor(hovered)
                                    }
                                }
                            }

                            // 弹幕颜色选择（FluColorPicker：内置取色面板，
                            // 按钮中央色块实时反映当前弹幕颜色）。小窗模式下隐藏
                            FluColorPicker {
                                id: danmakuColorPicker
                                visible: !pageRoot.isMiniWindow
                                width: 30
                                height: 30
                                current: pageRoot.danmakuColor
                                titleText: "弹幕颜色"
                                cancelText: "取消"
                                okText: "确定"
                                Layout.alignment: Qt.AlignVCenter
                                onAccepted: pageRoot.danmakuColor = current
                            }

                            Item { Layout.fillWidth: true }

                            // 右侧：从右到左依次为全屏、小窗、音量、倍速、清晰度。
                            // 弹幕设置 2026-10-29 与字幕/编解码/播放信息一起收进
                            // 顶部设置抽屉，底部一行只剩播放控制
                            RowLayout {
                                layoutDirection: Qt.RightToLeft
                                spacing: 8
                                Layout.alignment: Qt.AlignVCenter

                                FluIconButton {
                                    id: fullscreenBtn
                                    iconSource: pageRoot.isFullScreen ? FluentIcons.BackToWindow : FluentIcons.FullScreen
                                    iconSize: 16
                                    iconColor: "#FFFFFF"
                                    hoverColor: "#26FFFFFF"
                                    pressedColor: "#40FFFFFF"
                                    onClicked: {
                                        closePopups()
                                        pageRoot.isFullScreen = !pageRoot.isFullScreen
                                    }
                                }

                                // 小窗播放：进入/退出独立置顶小窗
                                FluIconButton {
                                    id: miniWindowBtn
                                    iconSource: pageRoot.isMiniWindow ? FluentIcons.ClosePane : FluentIcons.OpenInNewWindow
                                    iconSize: 16
                                    iconColor: "#FFFFFF"
                                    hoverColor: "#26FFFFFF"
                                    pressedColor: "#40FFFFFF"
                                    onClicked: {
                                        closePopups()
                                        if (pageRoot.isMiniWindow) pageRoot.exitMiniWindow()
                                        else pageRoot.enterMiniWindow()
                                    }
                                }

                                FluIconButton {
                                    id: volumeBtn
                                    iconSource: {
                                        if (pageRoot.volume === 0) return FluentIcons.Mute
                                        if (pageRoot.volume <= 0.33) return FluentIcons.Volume1
                                        if (pageRoot.volume <= 0.66) return FluentIcons.Volume2
                                        return FluentIcons.Volume3
                                    }
                                    iconSize: 16
                                    iconColor: "#FFFFFF"
                                    hoverColor: "#26FFFFFF"
                                    pressedColor: "#40FFFFFF"
                                    onClicked: {
                                        var wasOpen = volumePopup.opened
                                        closePopups()
                                        if (!wasOpen) volumePopup.open()
                                    }
                                }

                                FluMenuBar {
                                    Layout.alignment: Qt.AlignVCenter
                                    delegate: FluMenuBarItem {
    id: mbItem
    textColor: "#FFFFFF"
    // 覆写背景：原版悬停色 FluTheme.itemHoverColor（6% 白）在黑色
    // 控制栏上不可见，改为与 FluIconButton 一致的 15%/25% 白。
    // 注意：原组件内部的 control id 外部不可见，须用自身 id 引用
    background: Rectangle {
        implicitWidth: 30
        implicitHeight: 30
        radius: 3
        color: mbItem.pressed ? "#40FFFFFF"
                              : (mbItem.highlighted ? "#26FFFFFF" : "transparent")
    }
}
                                    FluMenu {
                                        id: speedMenu
                                        title: pageRoot.currentSpeed
                                        onAboutToShow: closePopups()
                                        FluMenuItem { text: "0.5x"; onTriggered: pageRoot.playbackSpeed = 0.5 }
                                        FluMenuItem { text: "1.0x"; onTriggered: pageRoot.playbackSpeed = 1.0 }
                                        FluMenuItem { text: "1.25x"; onTriggered: pageRoot.playbackSpeed = 1.25 }
                                        FluMenuItem { text: "1.5x"; onTriggered: pageRoot.playbackSpeed = 1.5 }
                                        FluMenuItem { text: "2.0x"; onTriggered: pageRoot.playbackSpeed = 2.0 }
                                    }
                                }

                                // 编解码菜单已迁到顶部控制栏右侧（2026-10-16）：
                                // 与字幕、播放信息并列，顺序 字幕→编解码→播放信息

                                FluMenuBar {
                                    Layout.alignment: Qt.AlignVCenter
                                    delegate: FluMenuBarItem {
    id: mbItem
    textColor: "#FFFFFF"
    // 覆写背景：原版悬停色 FluTheme.itemHoverColor（6% 白）在黑色
    // 控制栏上不可见，改为与 FluIconButton 一致的 15%/25% 白。
    // 注意：原组件内部的 control id 外部不可见，须用自身 id 引用
    background: Rectangle {
        implicitWidth: 30
        implicitHeight: 30
        radius: 3
        color: mbItem.pressed ? "#40FFFFFF"
                              : (mbItem.highlighted ? "#26FFFFFF" : "transparent")
    }
}
                                    FluMenu {
                                        id: qualityMenu
                                        title: pageRoot.currentQuality || "清晰度"
                                        onAboutToShow: closePopups()
                                        Repeater {
                                            model: pageRoot.qualityList
                                            FluMenuItem {
                                                text: modelData.qualityName || ""
                                                onTriggered: {
                                                    var qid = modelData.qualityId || 0
                                                    if (qid > 0 && pageRoot.aid !== "" && pageRoot.cid !== "") {
                                                        pageRoot.currentQualityId = qid
                                                        pageRoot.currentQuality = modelData.qualityName || ""
                                                        pageRoot._savedPosition = mpvPlayer.position
                                                        pageRoot._switchingStream = true
                                                        heartbeatTimer.stop()
                                                        // 【关键修复】番剧模式下走 PGC 专用接口；普通视频走 UGC 接口
                                                        // 注意：只有 FLV 的番剧没有 DASH 缓存，切清晰度必须重新请求 PGC playurl。
                                                        if (pageRoot.isBangumi && pageRoot.epId) {
                                                            // 用户显式点击清晰度 → exact qid（forceMaxQuality=false）。
                                                            // DASH 缓存番剧：直接走缓存切换，完美；
                                                            // Only-FLV 番剧：如果服务器没有该 qid 的 FLV encode 会静默降级，
                                                            // playUrlReady 返回真实 quality，UI 自动校正显示。
                                                            PlayUrlManager.getSeasonPlayUrl(
                                                                pageRoot.cid, qid,
                                                                pageRoot.epId, pageRoot.seasonType,
                                                                pageRoot.bvid, pageRoot.aid,
                                                                false /* forceMaxQuality */,
                                                                pageRoot.seasonId || "")
                                                        } else {
                                                            PlayUrlManager.getPlayUrl(pageRoot.aid, pageRoot.cid, qid)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // 高级音质入口（杜比全景声 / Hi-Res 无损）：
                                // 只有当前视频真的提供这两档时才出现，图标高亮（主题蓝）= 正在用高音质。
                                // 位置在清晰度**左侧**：父级 RowLayout 是 RightToLeft，
                                // 声明得越靠后越靠左，所以必须放在清晰度菜单之后。
                                FluMenuBar {
                                    id: premiumAudioBar
                                    Layout.alignment: Qt.AlignVCenter
                                    visible: pageRoot.premiumAudioOptions.length > 0
                                    delegate: FluMenuBarItem {
                                        id: premiumAudioItem
                                        // 只放图标不显示文字：7+16+7 = 30，与旁边
                                        // FluIconButton 的点击区一致
                                        leftPadding: 7
                                        rightPadding: 7
                                        topPadding: 7
                                        bottomPadding: 7
                                        contentItem: FluIcon {
                                            iconSource: FluentIcons.MusicNote
                                            iconSize: 16
                                            color: pageRoot.premiumAudioActive ? "#00AEEC" : "#FFFFFF"
                                        }
                                        background: Rectangle {
                                            implicitWidth: 30
                                            implicitHeight: 30
                                            radius: 3
                                            color: premiumAudioItem.pressed ? "#40FFFFFF"
                                                 : (premiumAudioItem.highlighted ? "#26FFFFFF" : "transparent")
                                        }
                                    }

                                    FluMenu {
                                        id: premiumAudioMenu
                                        title: "高音质"
                                        onAboutToShow: closePopups()
                                        Repeater {
                                            model: pageRoot.premiumAudioOptions
                                            FluMenuItem {
                                                text: modelData.label || ""
                                                // 打勾 = 当前实际在用的那一档；
                                                // 再点一次即关闭，回到标准音质
                                                checkable: true
                                                checked: pageRoot.currentAudioId === modelData.id
                                                onTriggered: pageRoot.selectPremiumAudio(modelData.id)
                                            }
                                        }
                                    }
                                }

                            }
                        }
                    }

                    // 音量弹出面板
                    Popup {
                        id: volumePopup
                        parent: volumeBtn
                        width: 48
                        height: 160
                        x: (parent.width - width) / 2
                        y: -height - 10
                        modal: false
                        closePolicy: Popup.CloseOnEscape
                        padding: 0
                        background: Rectangle {
                            radius: 5
                            // 跟主题走：暗色 43,43,43 / 亮色纯白，配方与 FluPopup
                            // 自带背景一致，阴影半径跟圆角。原先是固定 #2B2B2B，
                            // 亮色主题下就成了一块突兀的黑板
                            color: FluTheme.dark ? Qt.rgba(43/255, 43/255, 43/255, 1)
                                                 : Qt.rgba(1, 1, 1, 1)
                            FluShadow { radius: 5 }
                        }

                        Column {
                            anchors.fill: parent
                            topPadding: 8
                            bottomPadding: 8
                            spacing: 8

                            FluText {
                                id: volumePercent
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: Math.round(pageRoot.volume * 100) + "%"
                                font: FluTextStyle.Caption
                                color: FluTheme.fontPrimaryColor
                            }

                            // 音量条：直接用 FluentUI 的 Slider（orientation: Qt.Vertical），
                            // 与进度条、设置抽屉里的滑块同一套样式。
                            // 之前手写一根，是因为垂直模式的 FluSlider implicitHeight 固定
                            // 为 180，塞进 160 高的弹层里会把上面的百分比文字顶出去、整体
                            // 错位；这里按"剩余空间"给高度就正常了。
                            // tooltipEnabled 关掉：百分比已经常驻显示在上方，不需要再弹一个
                            FluSlider {
                                id: volumeSlider
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 32
                                // 高度按剩余空间算：Column 不会拉伸子项，而垂直模式的
                                // FluSlider implicitHeight 固定 180，写死或不管都会把
                                // 上面的百分比文字顶出弹层（就是之前"排版错乱"的原因）
                                height: Math.max(80, parent.height - parent.topPadding
                                                    - parent.bottomPadding
                                                    - volumePercent.height - parent.spacing)
                                orientation: Qt.Vertical
                                from: 0
                                to: 1
                                stepSize: 0.01
                                value: pageRoot.volume
                                tooltipEnabled: false
                                onMoved: pageRoot.volume = value
                            }
                        }
                    }
                }
            }

            // ---- 底部信息面板 ----
            Column {
                id: bottomPanel
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                visible: !pageRoot.isFullScreen
                spacing: pageRoot.smallSpacing

                // 视频标题
                FluText {
                    id: titleLabel
                    text: pageRoot.videoTitle
                    font: FluTextStyle.Subtitle
                    color: FluTheme.fontPrimaryColor
                    wrapMode: Text.Wrap
                    width: parent.width
                    maximumLineCount: 2
                    elide: Text.ElideRight

                    // 悬停检测（无点击处理，不影响下层交互）
                    MouseArea {
                        id: titleHoverArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }

                    // 视频简介不为空时，悬停标题显示简介
                    //
                    // **必须自己给 x/y**：FluTooltip 的默认定位是
                    //   x: (parent.width - implicitWidth) / 2
                    //   y: -implicitHeight - 3
                    // 用的是"内容单行自然宽度"，而这里用 width 把宽度限制成了 480。
                    // 简介一长，implicitWidth 可能是几千像素 → x 变成很大的负数，
                    // Popup 再被窗口边界修正拉回来，于是 tooltip 一会儿贴左、一会儿
                    // 居中、一会儿贴右（完全取决于这条简介有多长）。按实际 width/
                    // height 定位后，恒定居中在标题正上方。
                    FluTooltip {
                        visible: titleHoverArea.containsMouse && pageRoot.description !== ""
                        text: pageRoot.description
                        delay: 500
                        width: Math.min(implicitWidth, 480)
                        x: parent ? (parent.width - width) / 2 : 0
                        y: -height - 3
                        // 简介可能非常长：不限高会顶出窗口上沿，被 Popup 的边界修正
                        // 之后纵向也开始"跳"。这里限制 12 行，超出时最后一行末尾省略；
                        // 完整内容看下方的"视频简介"面板。
                        contentItem: FluText {
                            text: pageRoot.description
                            font: FluTextStyle.Body
                            wrapMode: Text.Wrap
                            maximumLineCount: 12
                            elide: Text.ElideRight
                        }
                    }
                }

                // UP主信息栏
                FluFrame {
                    width: parent.width
                    radius: 6
                    padding: 10

                    RowLayout {
                        id: upInfoRow
                        anchors.fill: parent
                        spacing: 0

                        // ===== 联合投稿：多位作者横向排列（可拖动，滚动条隐藏）=====
                        Flickable {
                            id: jointAuthorStrip
                            Layout.fillWidth: true
                            Layout.preferredHeight: 48
                            Layout.alignment: Qt.AlignVCenter
                            visible: pageRoot.isJointVideo && pageRoot.videoAuthors.length > 0
                            clip: true
                            contentWidth: jointAuthorRow.width
                            contentHeight: height
                            boundsBehavior: Flickable.StopAtBounds
                            flickableDirection: Flickable.HorizontalFlick
                            ScrollBar.horizontal: FluScrollBar { policy: ScrollBar.AlwaysOff }

                            Row {
                                id: jointAuthorRow
                                spacing: 18
                                anchors.verticalCenter: parent.verticalCenter

                                Repeater {
                                    model: pageRoot.videoAuthors

                                    Row {
                                        spacing: 5
                                        anchors.verticalCenter: parent.verticalCenter

                                        AvatarWithPendant {
                                            avatarSize: 36
                                            face: modelData.face || ""
                                            verifyType: modelData.verify === undefined ? -1 : modelData.verify
                                            isVip: modelData.vip === true
                                            placeholderText: modelData.name ? modelData.name.charAt(0) : "UP"
                                            anchors.verticalCenter: parent.verticalCenter
                                        }

                                        Column {
                                            spacing: 2
                                            anchors.verticalCenter: parent.verticalCenter

                                            FluText {
                                                text: modelData.name || ""
                                                font: FluTextStyle.Body
                                                color: modelData.vip === true ? "#FB7299" : FluTheme.fontPrimaryColor

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.ArrowCursor
                                                    onClicked: pageRoot.openUpProfileById(modelData.mid)
                                                }
                                            }

                                            // 身份：UP主 / 参演 / 配音…（B站 staff 里的 title）
                                            FluText {
                                                text: (modelData.title && modelData.title.length > 0)
                                                      ? modelData.title : "参演"
                                                font: FluTextStyle.Caption
                                                color: FluTheme.fontSecondaryColor
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // 单人作者区：用普通 Row（顺序排布，间距完全可控）。
                        // 不用 RowLayout 是因为它按"格子"分配宽度，实测会产生 20~30px 的隐形间隙，
                        // spacing / leftMargin 都改不动。
                        Row {
                            Layout.fillWidth: !pageRoot.isJointVideo
                            visible: !pageRoot.isJointVideo
                            spacing: 6

                            Rectangle {
                                id: upAvatarBox
                                width: 44
                                height: 44
                                radius: 22
                                color: "#40FFFFFF"
                                antialiasing: true
                                anchors.verticalCenter: parent.verticalCenter

                                AvatarWithPendant {
                                    anchors.centerIn: parent
                                    avatarSize: 40
                                    face: pageRoot.upFace
                                    pendantImage: pageRoot.upPendantImage
                                    verifyType: pageRoot.upVerify
                                    isVip: pageRoot.upVipType > 0
                                    hasCollect: pageRoot.upHasCollect
                                    placeholderText: "UP"
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.ArrowCursor
                                    onClicked: pageRoot.openUpProfile()
                                }
                            }

                            Column {
                                id: upNameCol
                                spacing: 2
                                anchors.verticalCenter: parent.verticalCenter

                                FluText {
                                    text: pageRoot.upName
                                    font: FluTextStyle.Body
                                    color: pageRoot.upVipType > 0 ? "#FB7299" : FluTheme.fontPrimaryColor

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.ArrowCursor
                                        onClicked: pageRoot.openUpProfile()
                                    }
                                }

                                FluText {
                                    // "18.5万粉丝 · 1.2万视频"
                                    // 粉丝数与投稿数来自两个不同请求，到达顺序不固定：
                                    // 粉丝还没到就先不显示；投稿数没到则只显示粉丝数。
                                    // 投稿数与播放量等同一套换算规则（1万 -> X.X万，
                                    // 1亿 -> X.X亿），与官方显示一致。
                                    text: pageRoot.upFans === ""
                                          ? ""
                                          : (pageRoot.upArchiveCount > 0
                                             ? pageRoot.upFans + " · "
                                               + pageRoot.formatNumber(pageRoot.upArchiveCount)
                                               + "视频"
                                             : pageRoot.upFans)
                                    font: FluTextStyle.Caption
                                    color: FluTheme.fontSecondaryColor
                                    visible: text !== ""
                                }
                            }
                            // 名称与关注按钮之间留点空隙（Row 的 spacing 是 6，
                            // 这里额外加 10，避免按钮贴着名字）
                            Item {
                                width: 10
                                height: 1
                            }

                            Loader {
                                anchors.verticalCenter: parent.verticalCenter
                                // 普通 Row 里不用 Layout.*，直接给尺寸
                                width: 70
                                height: 30
                                sourceComponent: pageRoot.isFollowing ? followPlainBtn : followFilledBtn
                                // 联合投稿：关注对象不明确（多作者），隐藏关注按钮
                                visible: !pageRoot.isJointVideo

                                Component {
                                    id: followFilledBtn
                                    FluFilledButton {
                                        text: "+ 关注"
                                        anchors.fill: parent
                                        onClicked: {
                                            if (pageRoot.mid === "") return
                                            if (!pageRoot.requireLogin()) return
                                            InteractionManager.followUser(pageRoot.mid, 1)
                                            pageRoot.isFollowing = true
                                        }
                                    }
                                }
                                Component {
                                    id: followPlainBtn
                                    FluButton {
                                        text: "已关注"
                                        anchors.fill: parent
                                        onClicked: {
                                            if (pageRoot.mid === "") return
                                            if (!pageRoot.requireLogin()) return
                                            InteractionManager.followUser(pageRoot.mid, 2)
                                            pageRoot.isFollowing = false
                                        }
                                    }
                                }
                            }
                        }

                        Row {
                            spacing: 12
                            // 靠右对齐：作者区是唯一的 fillWidth 项，这里再显式右对齐兜底
                            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                            Layout.rightMargin: 0

                            Row {
                                spacing: 4
                                visible: pageRoot.onlineCount !== ""

                                FluIcon {
                                    iconSource: FluentIcons.Calories
                                    iconSize: 12
                                    color: "#FF6699"
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                FluText {
                                    text: pageRoot.onlineCount
                                    font: FluTextStyle.Caption
                                    color: "#FF6699"
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            FluText {
                                text: pageRoot.viewCount + "播放"
                                font: FluTextStyle.Caption
                                color: FluTheme.fontSecondaryColor
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            FluText {
                                text: pageRoot.danmakuCount + "弹幕"
                                font: FluTextStyle.Caption
                                color: FluTheme.fontSecondaryColor
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            FluText {
                                text: pageRoot.pubDate
                                font: FluTextStyle.Caption
                                color: FluTheme.fontSecondaryColor
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                    }
                }

                // 互动按钮栏
                FluFrame {
                    width: parent.width
                    radius: 6
                    padding: 8

                    RowLayout {
                        anchors.fill: parent
                        spacing: 12

                        // 视频简介：tooltip 只做预览（最多 12 行），完整内容从底部
                        // 弹出这个面板看。放最左，点赞/点踩/投币/收藏整体靠右。
                        FluButton {
                            Layout.preferredHeight: 34
                            Layout.preferredWidth: 100
                            background: Rectangle {
                                color: "transparent"
                                radius: 4
                            }
                            contentItem: RowLayout {
                                anchors.fill: parent
                                spacing: 0

                                Item { Layout.fillWidth: true }

                                IconFontIcon {
                                    name: "message"
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    iconColor: FluTheme.fontPrimaryColor
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                FluText {
                                    text: "视频简介"
                                    font: FluTextStyle.Body
                                    color: FluTheme.fontPrimaryColor
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Item { Layout.fillWidth: true }
                            }
                            onClicked: pageRoot.openDescSheet()
                        }

                        // 紧跟在"视频简介"按钮右侧，同一位置只显示一条：
                        //   1) 有作者声明 → 显示声明（如"含AI生成内容"）
                        //   2) 没有声明但有 no_reprint → "未经作者授权 禁止转载"
                        //   3) 两者都没有 → 整块隐藏，不留空隙
                        Row {
                            visible: pageRoot.argueMsg !== "" || pageRoot.noReprint
                            spacing: 4
                            // 给个确定高度：子项用 verticalCenter 对齐时不会再反过来
                            // 依赖 Row 自身高度（避免绑定循环告警），顺带与按钮同高
                            Layout.preferredHeight: 34
                            Layout.alignment: Qt.AlignVCenter

                            FluIcon {
                                // 声明用 info（次要色）；"禁止转载"换成禁止符并用主题红，
                                // 后者是限制性提示，需要比灰字更醒目
                                iconSource: pageRoot.argueMsg !== ""
                                            ? FluentIcons.Info
                                            : FluentIcons.StatusCircleBlock
                                iconSize: 13
                                iconColor: pageRoot.argueMsg !== ""
                                           ? FluTheme.fontSecondaryColor
                                           : Theme.error
                                // FluIcon 是 Text：高度取字体行高（13px 字号约 16px 高），
                                // 而图标字形是按**基线**画的、视觉中心天生偏上；
                                // verticalCenter 对的是盒子中心而非字形中心，所以要补偏移。
                                //
                                // 偏移必须**按字形分开给**：不同 glyph 在 em box 里的位置
                                // 并不一致，Info（圆圈 i）要补 2px，StatusCircleBlock（禁止符）
                                // 的圆更大、重心更低，补 1px 就够，用同一个值必然有一个偏。
                                // 换字号时按比例缩放（大致 iconSize * 0.15 / 0.08）。
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.verticalCenterOffset: pageRoot.argueMsg !== "" ? 2 : 1
                            }

                            FluText {
                                text: pageRoot.argueMsg !== ""
                                      ? pageRoot.argueMsg
                                      : "未经作者授权 禁止转载"
                                font: FluTextStyle.Caption
                                color: FluTheme.fontSecondaryColor
                                anchors.verticalCenter: parent.verticalCenter
                                // 争议类提示可能较长，限宽省略，别把右边的互动按钮挤走
                                width: Math.min(implicitWidth, 220)
                                elide: Text.ElideRight
                            }
                        }

                        // 撑开：把后面的互动按钮整组推到右端
                        Item { Layout.fillWidth: true }

                        FluButton {
                            Layout.preferredHeight: 34
                            Layout.preferredWidth: 100
                            background: Rectangle {
                                color: pageRoot.isLiked ? "#FF6699" : "transparent"
                                radius: 4
                            }
                            contentItem: RowLayout {
                                anchors.fill: parent
                                spacing: 0

                                Item { Layout.fillWidth: true }

                                IconFontIcon {
                                    name: "thumb-up"
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    iconColor: pageRoot.isLiked ? "#FFFFFF" : FluTheme.fontPrimaryColor
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                FluText {
                                    text: "点赞" + pageRoot.likeCount
                                    font: FluTextStyle.Body
                                    color: pageRoot.isLiked ? "#FFFFFF" : FluTheme.fontPrimaryColor
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Item { Layout.fillWidth: true }
                            }
                            onClicked: {
                                if (pageRoot.aid === "") return
                                if (!pageRoot.requireLogin()) return
                                if (pageRoot.isDisliked) {
                                    pageRoot.isDisliked = false
                                }
                                var newLiked = !pageRoot.isLiked
                                InteractionManager.likeVideo(pageRoot.aid, newLiked ? 1 : 2)
                                pageRoot.rawLikeCount += newLiked ? 1 : -1
                                pageRoot.likeCount = pageRoot.formatNumber(pageRoot.rawLikeCount)
                                pageRoot.isLiked = newLiked
                            }
                        }

                        FluButton {
                            Layout.preferredHeight: 34
                            Layout.preferredWidth: 100
                            background: Rectangle {
                                color: pageRoot.isDisliked ? "#999999" : "transparent"
                                radius: 4
                            }
                            contentItem: RowLayout {
                                anchors.fill: parent
                                spacing: 0

                                Item { Layout.fillWidth: true }

                                IconFontIcon {
                                    name: "thumb-down"
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    iconColor: pageRoot.isDisliked ? "#FFFFFF" : FluTheme.fontPrimaryColor
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                FluText {
                                    text: "点踩"
                                    font: FluTextStyle.Body
                                    color: pageRoot.isDisliked ? "#FFFFFF" : FluTheme.fontPrimaryColor
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Item { Layout.fillWidth: true }
                            }
                            onClicked: {
                                if (pageRoot.aid === "") return
                                if (!pageRoot.requireLogin()) return
                                pageRoot.lastDislikeOldLiked = pageRoot.isLiked
                                pageRoot.lastDislikeOldDisliked = pageRoot.isDisliked
                                if (pageRoot.isLiked) {
                                    pageRoot.rawLikeCount -= 1
                                    pageRoot.likeCount = pageRoot.formatNumber(pageRoot.rawLikeCount)
                                    pageRoot.isLiked = false
                                }
                                pageRoot.isDisliked = !pageRoot.lastDislikeOldDisliked
                                InteractionManager.dislikeVideo(pageRoot.aid, pageRoot.isDisliked ? 1 : 0, pageRoot.isLiked ? 1 : 0)
                            }
                        }

                        FluButton {
                            id: coinButton
                            Layout.preferredHeight: 34
                            Layout.preferredWidth: 100
                            background: Rectangle {
                                color: pageRoot.isCoined ? "#00A1D6" : "transparent"
                                radius: 4
                            }
                            contentItem: RowLayout {
                                anchors.fill: parent
                                spacing: 0

                                Item { Layout.fillWidth: true }

                                IconFontIcon {
                                    name: "coin"
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    iconColor: pageRoot.isCoined ? "#FFFFFF" : FluTheme.fontPrimaryColor
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                FluText {
                                    text: "投币" + pageRoot.coinCount
                                    font: FluTextStyle.Body
                                    color: pageRoot.isCoined ? "#FFFFFF" : FluTheme.fontPrimaryColor
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Item { Layout.fillWidth: true }
                            }
                            onClicked: {
                                if (pageRoot.aid === "") return
                                if (!pageRoot.requireLogin()) return
                                coinMenu.popup()
                            }

                            FluMenu {
                                id: coinMenu
                                FluMenuItem {
                                    text: "投一个币"
                                    onClicked: {
                                        if (!pageRoot.requireLogin()) return
                                        pageRoot.lastCoinMultiply = 1
                                        pageRoot.lastCoinSelectLike = 0
                                        InteractionManager.coinVideo(pageRoot.aid, pageRoot.bvid, pageRoot.lastCoinMultiply, pageRoot.lastCoinSelectLike)
                                    }
                                }
                                FluMenuItem {
                                    text: "投两个币"
                                    onClicked: {
                                        if (!pageRoot.requireLogin()) return
                                        pageRoot.lastCoinMultiply = 2
                                        pageRoot.lastCoinSelectLike = 0
                                        InteractionManager.coinVideo(pageRoot.aid, pageRoot.bvid, pageRoot.lastCoinMultiply, pageRoot.lastCoinSelectLike)
                                    }
                                }
                            }
                        }

                        FluButton {
                            Layout.preferredHeight: 34
                            Layout.preferredWidth: 100
                            background: Rectangle {
                                color: pageRoot.isFavorited ? "#FFB800" : "transparent"
                                radius: 4
                            }
                            contentItem: RowLayout {
                                anchors.fill: parent
                                spacing: 0

                                Item { Layout.fillWidth: true }

                                IconFontIcon {
                                    name: "star"
                                    Layout.preferredWidth: 20
                                    Layout.preferredHeight: 20
                                    iconColor: pageRoot.isFavorited ? "#FFFFFF" : FluTheme.fontPrimaryColor
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                FluText {
                                    text: "收藏" + pageRoot.favoriteCount
                                    font: FluTextStyle.Body
                                    color: pageRoot.isFavorited ? "#FFFFFF" : FluTheme.fontPrimaryColor
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Item { Layout.fillWidth: true }
                            }
                            onClicked: {
                                if (pageRoot.aid === "") return
                                if (!pageRoot.requireLogin()) return
                                if (pageRoot.defaultFavoriteFid === "") {
                                    pageRoot.pendingFavoriteClick = true
                                    InteractionManager.getDefaultFavoriteFolder(pageRoot.aid)
                                    return
                                }
                                if (pageRoot.isFavorited) {
                                    InteractionManager.unfavoriteVideo(pageRoot.aid, pageRoot.defaultFavoriteFid)
                                    pageRoot.rawFavoriteCount -= 1
                                } else {
                                    InteractionManager.favoriteVideo(pageRoot.aid, pageRoot.defaultFavoriteFid, 1)
                                    pageRoot.rawFavoriteCount += 1
                                }
                                pageRoot.favoriteCount = pageRoot.formatNumber(pageRoot.rawFavoriteCount)
                                pageRoot.isFavorited = !pageRoot.isFavorited
                            }
                        }

                    }
                }

                // ===== 视频标签（单独一行，放在互动栏下方）=====
                Flickable {
                    id: bottomTagStrip
                    width: parent.width
                    height: 26
                    clip: true
                    visible: pageRoot.videoTags.length > 0
                    contentWidth: bottomTagRow.width
                    contentHeight: height
                    boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.HorizontalFlick
                    ScrollBar.horizontal: FluScrollBar { policy: ScrollBar.AlwaysOff }

                    Row {
                        id: bottomTagRow
                        spacing: 6
                        anchors.verticalCenter: parent.verticalCenter

                        Repeater {
                            model: pageRoot.videoTags

                            Rectangle {
                                height: 24
                                width: bottomTagText.implicitWidth + 20
                                radius: 12
                                anchors.verticalCenter: parent.verticalCenter
                                color: bottomTagHover.containsMouse ? FluTheme.itemHoverColor
                                                                    : FluTheme.frameColor

                                FluText {
                                    id: bottomTagText
                                    anchors.centerIn: parent
                                    text: modelData.name || ""
                                    font: FluTextStyle.Caption
                                    color: FluTheme.fontSecondaryColor
                                }

                                MouseArea {
                                    id: bottomTagHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    // 标签胶囊悬停保持默认箭头：内容区不出手指光标，
                                    // hover 底色变化仍由 containsMouse 提供反馈
                                    cursorShape: Qt.ArrowCursor
                                    // 标签点击 → 客户端自己的搜索结果页（切到搜索页并弹出结果），
                                    // 不再丢给系统浏览器打开 bilibili.com/tag/
                                    onClicked: GlobalState.openInAppSearch(modelData.name || "")
                                }
                            }
                        }
                    }
                }
            }
        }

        // ========== 右侧：标签切换区 ==========
        ColumnLayout {
            // 简介抽屉的宽度以它的左边缘为准（见 applyDescSheetGeometry）
            id: rightPanel
            Layout.preferredWidth: pageRoot.rightPanelWidth
            Layout.minimumWidth: pageRoot.rightPanelWidth
            Layout.maximumWidth: pageRoot.rightPanelWidth
            Layout.fillHeight: true
            visible: !pageRoot.isFullScreen
            spacing: 0

            // 顶部标签栏 + 关闭按钮
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                spacing: 0

                Item {
                    Layout.fillWidth: true
                    height: 40

                    Row {
                        id: pivotHeader
                        anchors.fill: parent
                        spacing: 0

                        Repeater {
                            model: pageRoot.pivotTabs

                            Rectangle {
                                width: pivotHeader.width / pageRoot.tabCount
                                height: 40
                                color: "transparent"

                                FluText {
                                    anchors.centerIn: parent
                                    text: modelData
                                    font: FluTextStyle.Body
                                    color: pageRoot.stackIndexToTabIndex(rightStack.currentIndex) === index ? FluTheme.primaryColor : FluTheme.fontSecondaryColor
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        // 点的是当前标签 → 回到该页顶端；否则正常切页
                                        if (pageRoot.stackIndexToTabIndex(rightStack.currentIndex) === index)
                                            pageRoot.scrollTabToTop(index)
                                        else
                                            pageRoot.switchTab(index)
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        height: 3
                        radius: 1.5
                        color: FluTheme.primaryColor
                        width: parent.width / pageRoot.tabCount * 0.5
                        x: pageRoot.stackIndexToTabIndex(rightStack.currentIndex) * (parent.width / pageRoot.tabCount) + (parent.width / pageRoot.tabCount - width) / 2
                        Behavior on x {
                            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                        }
                    }
                }

                FluIconButton {
                    iconSource: FluentIcons.ChromeClose
                    iconSize: 12
                    onClicked: {
                        closePopups()
                        App.closeVideo()
                    }
                }
            }

            // 内容区
            StackLayout {
                id: rightStack
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: 0
                onCurrentIndexChanged: {
                    // 懒加载推荐页和投稿页
                    // index 3: 推荐, index 4: 投稿
                    var recommendTabIndex = stackIndexOf("推荐")
                    if (currentIndex === recommendTabIndex && !pageRoot._relatedLoaded) {
                        pageRoot._relatedLoaded = true
                        loadRelated()
                    }
                    var uploadTabIndex = stackIndexOf("投稿")
                    if (currentIndex === uploadTabIndex && !pageRoot._uploadsLoaded) {
                        pageRoot._uploadsLoaded = true
                        loadUploads()
                    }
                }

                // ---------- 评论页 ----------
                Rectangle {
                    color: "transparent"
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 8

                        // 评论头部
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32

                            FluText {
                                text: pageRoot.commentSortByHeat ? "热门评论" : "最新评论"
                                font: FluTextStyle.Body
                                color: FluTheme.fontPrimaryColor
                                enabled: false
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                height: sortRow.implicitHeight + 6
                                width: sortRow.implicitWidth + 12
                                color: "transparent"
                                radius: 4
                                Layout.alignment: Qt.AlignVCenter

                                Row {
                                    id: sortRow
                                    anchors.centerIn: parent
                                    spacing: 4

                                    FluIcon {
                                        iconSource: FluentIcons.GlobalNavButton
                                        iconSize: 12
                                        color: FluTheme.fontSecondaryColor
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    FluText {
                                        text: pageRoot.commentSortByHeat ? "按热度" : "按时间"
                                        font: FluTextStyle.Caption
                                        color: FluTheme.fontSecondaryColor
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.ArrowCursor
                                    onClicked: { pageRoot.toggleCommentSort() }
                                }
                            }
                        }

                        // 评论列表
                        Flickable {
                            id: commentFlickable
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            contentHeight: commentList.height
                            boundsBehavior: Flickable.StopAtBounds
                            rightMargin: 12

                            ScrollBar.vertical: FluScrollBar {}

                            Column {
                                id: commentList
                                width: parent.width
                                spacing: 0

                                Repeater {
                                    model: pageRoot.commentModel

                                    Rectangle {
                                        id: commentItem
                                        width: parent.width
                                        height: commentItemLayout.height + 16
                                        color: "transparent"
                                        property int commentIndex: index
                                        property var parentModel: model

                                        // 布局诊断触发点（实现见 pageRoot.diagCommentLayout）。
                                        // 只在不一致时输出日志，正常路径零开销。
                                        //   · onCompleted → 首帧渲染后延迟一次，抓"渲染完还是错的"
                                        //   · onWidthChanged → 窗口缩放 / 小窗切换后重排
                                        //   · onHeightChanged → 高度落定但内容对不上
                                        Component.onCompleted: cmtLayoutAudit.auditFromStart()
                                        onWidthChanged: cmtLayoutAudit.auditFromStart()
                                        onHeightChanged: pageRoot.diagCommentLayout(
                                                             commentItem, commentItemLayout, model, "hchg")

                                        Timer {
                                            id: cmtLayoutAudit
                                            interval: 400
                                            repeat: false
                                            // 采样 4 次（0.4/0.8/1.2/1.6s）：错乱可能在
                                            // 图片解码、子评论加载之后才出现，只查一次
                                            // 容易漏。不用 repeatCount —— 当前环境不认
                                            // 这个属性（启动报"无法分配给不存在的属性"）
                                            property int _ticks: 0
                                            function auditFromStart() {
                                                _ticks = 0
                                                start()
                                            }
                                            onTriggered: {
                                                pageRoot.diagCommentLayout(
                                                    commentItem, commentItemLayout, model, "audit")
                                                _ticks += 1
                                                if (_ticks < 4) restart()
                                            }
                                        }

                                        // 右键"命中归属"标记：commentMetaAt() 从最深的子项
                                        // 往上找它，楼中楼行上也有同名标记 —— 近者优先，
                                        // 所以子评论赢过卡片。
                                        property var commentMeta: pageRoot.commentMetaOf(model.content, model.rpid)

                                        // 评论右键菜单（复制）。整张卡片只此一个右键 Handler，
                                        // 主评论与楼中楼都由它经 commentMetaAt() 判定归属
                                        // （原因见 commentMetaAt 的注释：两个重叠 Handler
                                        // 谁赢不稳定）。
                                        // 用 TapHandler 而不是铺一层 MouseArea：① 只接受右键，
                                        // 左键事件链完全不碰（拖拽滚动 / 链接点击不受影响）；
                                        // ② Handler 不是 Item，不参与布局，也不和卡片里已有的
                                        // 头像/用户名/图片 MouseArea 抢左键。
                                        TapHandler {
                                            acceptedButtons: Qt.RightButton
                                            onTapped: function(eventPoint) {
                                                var sp = eventPoint.scenePosition
                                                var meta = pageRoot.commentMetaAt(commentItem, sp.x, sp.y)
                                                               || commentItem.commentMeta   // 兜底：至少给主评论
                                                if (!meta) return
                                                pageRoot.openCommentContextMenu(meta.text, meta.permalink,
                                                                                eventPoint, commentItem)
                                            }
                                        }

                                        ColumnLayout {
                                            id: commentItemLayout
                                            anchors.top: parent.top
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.topMargin: 8
                                            anchors.leftMargin: 8
                                            anchors.rightMargin: 8
                                            spacing: 6

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 8

                                                // 头像可点击：打开评论作者的用户主页
                                                //（经 App 广播由当前可见导航页处理：关闭视频 + 打开主页）
                                                Item {
                                                    implicitWidth: 32
                                                    implicitHeight: 32
                                                    Layout.alignment: Qt.AlignTop

                                                    AvatarWithPendant {
                                                        anchors.fill: parent
                                                        face: model.face || ""
                                                        pendantImage: model.pendantImage || ""
                                                        avatarSize: 32
                                                        verifyType: model.verifyType !== undefined ? model.verifyType : -1
                                                        isVip: model.isVip === true
                                                        hasCollect: model.hasCollect === true
                                                    }

                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.ArrowCursor
                                                        onClicked: pageRoot.openCommentUserPage(model.mid, model.uname, model.face)
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 2

                                                    Row {
                                                        spacing: 4

                                                        FluText {
                                                            text: model.uname || ""
                                                            font: FluTextStyle.Caption
                                                            color: {
                                                                if (model.isTop)
                                                                    return FluTheme.primaryColor
                                                                if (model.isVip)
                                                                    return "#FB7299"
                                                                return FluTheme.fontSecondaryColor
                                                            }
                                                            anchors.verticalCenter: parent.verticalCenter

                                                            MouseArea {
                                                                anchors.fill: parent
                                                                cursorShape: Qt.ArrowCursor
                                                                onClicked: pageRoot.openCommentUserPage(model.mid, model.uname, model.face)
                                                            }
                                                        }

                                                        Image {
                                                            source: pageRoot.levelIconSource(model.level, model.isSeniorMember === true)
                                                            width: 32
                                                            height: 16
                                                            sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
                                                            fillMode: Image.PreserveAspectFit
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            visible: model.level > 0
                                                            asynchronous: true
                                                        }

                                                        // 粉丝勋章：胶囊底 + 名字 + 等级，配色全部来自
                                                        // 接口的 fans_detail。与 UP 标签**同显** —— UP 主本人
                                                        // 也可能佩戴粉丝牌，接口是把两者一起下发的
                                                        CommentMedal {
                                                            medalName: model.medalName || ""
                                                            medalLevel: model.medalLevel || 0
                                                            bgColorHex: model.medalBgColor || ""
                                                            nameColorHex: model.medalNameColor || ""
                                                            levelColorHex: model.medalLevelColor || ""
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            visible: medalLevel > 0
                                                        }

                                                        Image {
                                                            source: "qrc:/BiliQt/icons/level/user-up.svg"
                                                            width: 32
                                                            height: 16
                                                            sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
                                                            fillMode: Image.PreserveAspectFit
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            visible: pageRoot.isUpAuthor(model.mid)
                                                            asynchronous: true
                                                        }

                                                        FluText {
                                                            text: "置顶"
                                                            font: FluTextStyle.Caption
                                                            color: FluTheme.primaryColor
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            visible: model.isTop
                                                        }
                                                    }

                                                    // 发布时间 / IP 归属地：移到用户名下方，与用户名、正文同列。
                                                    // 文本格式沿用原操作栏，只换位置。
                                                    RowLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 8

                                                        FluText {
                                                            text: GlobalState.formatCommentTime(model.ctime)
                                                            font: FluTextStyle.Caption
                                                            color: FluTheme.fontSecondaryColor
                                                            Layout.alignment: Qt.AlignVCenter
                                                        }

                                                        FluText {
                                                            text: model.ipLocation || ""
                                                            font: FluTextStyle.Caption
                                                            color: FluTheme.fontSecondaryColor
                                                            Layout.alignment: Qt.AlignVCenter
                                                            visible: model.ipLocation && model.ipLocation !== ""
                                                        }
                                                    }

                                                    CommentRichText {
                                                        segments: pageRoot.commentSegmentsOf(model.content, model.emotes, false, pageRoot.jumpInfosOf(model), null, pageRoot.atMidMapOf(model))
                                                        bodyFont: FluTextStyle.Body
                                                        bodyColor: FluTheme.fontPrimaryColor
                                                        Layout.fillWidth: true
                                                        Layout.preferredWidth: 0
                                                        Layout.topMargin: 14
                                                        onLinkActivated: function(link) {
                                                            // 时间戳：本页有播放器上下文，跳转进度
                                                            //（是否可点已在格式化阶段按"数字边界 + 不超时长"校验过）
                                                            if (link.indexOf("timestamp:") === 0) {
                                                                pageRoot.doSeek(parseInt(link.substring("timestamp:".length), 10))
                                                            } else if (!GlobalState.openCommentLink(link, App)) {
                                                                // App 必须显式传入：GlobalState 是 pragma Singleton，
                                                                // 内部解析不到 main.cpp 的上下文属性 App
                                                                console.warn("[VideoPlayerPage] 未识别的评论链接:", link)
                                                            }
                                                        }
                                                    }

                                                    Grid {
                                                        Layout.topMargin: 4
                                                        Layout.fillWidth: true
                                                        property int imageCount: pageRoot.commentPicCount(commentItem.parentModel.pictures)
                                                        columns: pageRoot.commentGridColumns(imageCount)
                                                        rowSpacing: pageRoot.commentImageSpacing
                                                        columnSpacing: pageRoot.commentImageSpacing

                                                        Repeater {
                                                            model: pageRoot.commentPicCount(commentItem.parentModel.pictures)

                                                            Rectangle {
                                                                id: mainImageContainer
                                                                property var pic: pageRoot.commentPicAt(commentItem.parentModel.pictures, index)
                                                                property int picCount: pageRoot.commentPicCount(commentItem.parentModel.pictures)
                                                                property bool isSinglePic: picCount === 1
                                                                // 接口没给 img_width/img_height 时，用解码出来的真实宽高比回填
                                                                property real decodedRatio: 0
                                                                property real picRatio: {
                                                                    if (pic.width > 0 && pic.height > 0)
                                                                        return pic.height / pic.width
                                                                    if (decodedRatio > 0)
                                                                        return decodedRatio
                                                                    return 0
                                                                }
                                                                // 长图：高/宽 超过 2.6 倍（与 PiliPlus isLongPic 同口径）
                                                                property bool isLongPic: picRatio > pageRoot.commentImageMaxRatio
                                                                // 单图按原始比例、多图正方形（见 commentCellSize 注释）
                                                                property size cellSize: pageRoot.commentCellSize(commentItemLayout.width - 48,
                                                                                                                picCount, pic.width, picRatio)

                                                                width: cellSize.width
                                                                height: cellSize.height
                                                                radius: 6
                                                                color: FluTheme.frameColor
                                                                clip: true
                                                                visible: pic.imgSrc && pic.imgSrc !== ""
                                                                layer.enabled: true
                                                                layer.samples: 4
                                                                layer.smooth: true
                                                                layer.effect: MultiEffect {
                                                                    maskEnabled: true
                                                                    maskSource: ShaderEffectSource {
                                                                        sourceItem: Rectangle {
                                                                            width: mainImageContainer.width
                                                                            height: mainImageContainer.height
                                                                            radius: mainImageContainer.radius
                                                                            color: "black"
                                                                        }
                                                                        hideSource: true
                                                                        live: true
                                                                    }
                                                                }

                                                                Loader {
                                                                    anchors.fill: parent
                                                                    sourceComponent: pic.isAnimated ? commentAnimatedImageComponent : commentStaticImageComponent
                                                                }

                                                                Component {
                                                                    id: commentStaticImageComponent
                                                                    AppImage {
                                                                        anchors.fill: parent
                                                                        // 单图（非长图）取原比例图不裁；其余（多图任意 / 单图长图）都让 CDN 按容器比例裁；
                                                                        // 注意不能用 "@Ww_Hh.jpg"（无 _1c）—— contain 语义会把长图缩成细条再放大，排布就糊了
                                                                        source: GlobalState.fixImageUrl(pageRoot.commentThumbUrl(
                                                                                                                                        mainImageContainer.pic,
                                                                                                                                        mainImageContainer.width,
                                                                                                                                        mainImageContainer.height,
                                                                                                                                        !mainImageContainer.isSinglePic || mainImageContainer.isLongPic))
                                                                        fillMode: (mainImageContainer.isSinglePic && !mainImageContainer.isLongPic)
                                                                                  ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                                                                        verticalAlignment: mainImageContainer.isLongPic ? Image.AlignTop : Image.AlignVCenter
                                                                        asynchronous: true
                                                                        cache: true
                                                                        smooth: true
                                                                        // 缩略图是从 480/1080 缩下来的，开 mipmap 让缩小采样平滑，避免摩尔纹
                                                                        mipmap: true
                                                                        onSourceSizeChanged: {
                                                                            if (mainImageContainer.pic.width <= 0 && sourceSize.width > 0 && sourceSize.height > 0)
                                                                                mainImageContainer.decodedRatio = sourceSize.height / sourceSize.width
                                                                        }
                                                                    }
                                                                }

                                                                Component {
                                                                    id: commentAnimatedImageComponent
                                                                    AnimatedImage {
                                                                        anchors.fill: parent
                                                                        // 动图必须取原图，不能加任何 CDN 转换参数
                                                                        source: GlobalState.fixImageUrl(pageRoot.commentThumbUrl(
                                                                                                                                        mainImageContainer.pic,
                                                                                                                                        mainImageContainer.width,
                                                                                                                                        mainImageContainer.height,
                                                                                                                                        false))
                                                                        fillMode: (mainImageContainer.isSinglePic && !mainImageContainer.isLongPic)
                                                                                  ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                                                                        verticalAlignment: mainImageContainer.isLongPic ? Image.AlignTop : Image.AlignVCenter
                                                                        cache: true
                                                                        smooth: true
                                                                        playing: true
                                                                        onSourceSizeChanged: {
                                                                            if (mainImageContainer.pic.width <= 0 && sourceSize.width > 0 && sourceSize.height > 0)
                                                                                mainImageContainer.decodedRatio = sourceSize.height / sourceSize.width
                                                                        }
                                                                    }
                                                                }

                                                                // 长图角标：提示这张图只显示了顶部一截，点开可看完整
                                                                Rectangle {
                                                                    anchors.right: parent.right
                                                                    anchors.bottom: parent.bottom
                                                                    anchors.margins: 6
                                                                    width: mainLongTag.implicitWidth + 10
                                                                    height: mainLongTag.implicitHeight + 4
                                                                    radius: 4
                                                                    color: Qt.rgba(0, 0, 0, 0.55)
                                                                    visible: mainImageContainer.isLongPic

                                                                    FluText {
                                                                        id: mainLongTag
                                                                        anchors.centerIn: parent
                                                                        text: "长图"
                                                                        font: FluTextStyle.Caption
                                                                        color: "white"
                                                                    }
                                                                }

                                                                MouseArea {
                                                                    anchors.fill: parent
                                                                    // z:-1 垫底：让 FluImage 加载失败时的 Reload 按钮可点击，
                                                                    // 否则点击被图片预览事件截走
                                                                    z: -1
                                                                    cursorShape: Qt.ArrowCursor
                                                                    onClicked: {
                                                                        pageRoot.openCommentImagePreview(commentItem.parentModel.pictures, index)
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }

                                            // 操作栏：时间/IP 已上移到用户名下方，最左两个位置
                                            // 让给点赞/点踩，回复仍是第 3 个，弹性占位挪到末尾。
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Layout.topMargin: 6
                                                spacing: 16

                                                FluTextButton {
                                                    font: FluTextStyle.Caption
                                                    textColor: FluTheme.fontSecondaryColor
                                                    onClicked: {
                                                        if (pageRoot.aid === "" || !model.rpid || !pageRoot.commentModel || index < 0) return
                                                        if (!pageRoot.requireLogin()) return
                                                        var oldAction = model.action || 0
                                                        var newAction = oldAction === 1 ? 0 : 1
                                                        if (oldAction === 2) {
                                                            CommentManager.hateComment(model.rpid, pageRoot.aid, 1, 0)
                                                        }
                                                        CommentManager.likeComment(model.rpid, pageRoot.aid, 1, newAction)
                                                        pageRoot.commentModel.setProperty(index, "action", newAction)
                                                        pageRoot.commentModel.setProperty(index, "like", model.like + (newAction === 1 ? 1 : -1))
                                                    }
                                                    contentItem: RowLayout {
                                                        spacing: 4
                                                        IconFontIcon {
                                                            name: "thumb-up"
                                                            Layout.preferredWidth: 16
                                                            Layout.preferredHeight: 16
                                                            iconColor: model.action === 1 ? FluTheme.primaryColor : FluTheme.fontSecondaryColor
                                                            Layout.alignment: Qt.AlignVCenter
                                                        }
                                                        FluText {
                                                            text: GlobalState.formatNumber(model.like)
                                                            font: FluTextStyle.Caption
                                                            color: model.action === 1 ? FluTheme.primaryColor : FluTheme.fontSecondaryColor
                                                            Layout.alignment: Qt.AlignVCenter
                                                        }
                                                    }
                                                }

                                                FluTextButton {
                                                    font: FluTextStyle.Caption
                                                    textColor: model.action === 2 ? FluTheme.primaryColor : FluTheme.fontSecondaryColor
                                                    onClicked: {
                                                        if (pageRoot.aid === "" || !model.rpid || !pageRoot.commentModel || index < 0) return
                                                        if (!pageRoot.requireLogin()) return
                                                        var oldAction = model.action || 0
                                                        var newAction = oldAction === 2 ? 0 : 2
                                                        if (oldAction === 1) {
                                                            CommentManager.likeComment(model.rpid, pageRoot.aid, 1, 0)
                                                        }
                                                        CommentManager.hateComment(model.rpid, pageRoot.aid, 1, newAction === 2 ? 1 : 0)
                                                        pageRoot.commentModel.setProperty(index, "action", newAction)
                                                        if (oldAction === 1) pageRoot.commentModel.setProperty(index, "like", model.like - 1)
                                                    }
                                                    contentItem: RowLayout {
                                                        spacing: 0
                                                        IconFontIcon {
                                                            name: "thumb-down"
                                                            Layout.preferredWidth: 16
                                                            Layout.preferredHeight: 16
                                                            iconColor: model.action === 2 ? FluTheme.primaryColor : FluTheme.fontSecondaryColor
                                                            Layout.alignment: Qt.AlignVCenter
                                                        }
                                                    }
                                                }

                                                FluTextButton {
                                                    text: "回复"
                                                    font: FluTextStyle.Caption
                                                    textColor: FluTheme.fontSecondaryColor
                                                    onClicked: {
                                                        if (!pageRoot.requireLogin()) return
                                                        pageRoot.replyRpid = model.rpid || ""
                                                        pageRoot.replyRootRpid = (model.root && model.root !== "0") ? model.root : (model.rpid || "")
                                                        pageRoot.replyToUser = model.uname || ""
                                                        // 点击回复即聚焦输入框，用户可直接输入
                                                        commentInput.forceActiveFocus()
                                                    }
                                                }

                                                // UP 主觉得很赞（接口 up_action.like）
                                                FluText {
                                                    Layout.alignment: Qt.AlignVCenter
                                                    Layout.leftMargin: 8
                                                    visible: model.upLiked === true
                                                    text: "UP主觉得很赞"
                                                    font: FluTextStyle.Caption
                                                    color: "#00AEEC"
                                                }

                                                Item { Layout.fillWidth: true }
                                            }

                                            // ====== 展开/收起子评论按钮 ======
                                            FluTextButton {
                                                Layout.alignment: Qt.AlignLeft
                                                Layout.topMargin: 2
                                                text: model.repliesExpanded ? "收起回复" : "共" + (model.count || 0) + "条回复>"
                                                font: FluTextStyle.Caption
                                                textColor: "#00A1D6"
                                                topPadding: 0
                                                bottomPadding: 0
                                                visible: (model.count || 0) > 0
                                                onClicked: {
                                                    var before = model.repliesExpanded
                                                    var after = !before
                                                    pageRoot.commentModel.setProperty(index, "repliesExpanded", after)
                                                    pageRoot.commentModel.setProperty(index, "repliesPage", 1)
                                                    if (after && model.aid !== "" && model.rpid !== "") {
                                                        CommentManager.getSubComments(model.aid, model.rpid, 1, 10)
                                                    }
                                                    if (!after) {
                                                        commentFlickable.contentY = commentItem.y
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // 子评论列表（展开的楼中楼）：外层套一个圆角灰底，把
                                    // 这一整块包成独立区块，与主评论正文拉开层次。
                                    //   · 底色 FluTheme.frameColor —— 与本页评论图片的
                                    //     占位底色同源，且随明暗主题自适应（浅色 ≈
                                    //     #F3F3F3 / 深色 ≈ #383838）；
                                    //   · 圆角 Theme.radiusMedium(8) —— 项目里内层
                                    //     surface 的统一圆角（数值 = Theme.frameRadius，
                                    //     且大于块内图片的 4/6，满足「外大内小」）。
                                    // 只在外层加壳：内层 ColumnLayout 的子项结构一字未动，
                                    // 块内 `parent.subReplies` /
                                    // `parent.parent.parent.replyCandidates` 这些父子链
                                    // 因此完全不受影响。（内层保留原有缩进，便于对照 diff。）
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.topMargin: 4
                                        // 内层改用 anchors 定位，不再是本 Layout 的直接
                                        // 子项，所以要显式给出高度：内容高 + 上下各 8px
                                        implicitHeight: vpSubReplyLayout.implicitHeight + 16
                                        radius: Theme.radiusMedium
                                        color: FluTheme.frameColor
                                        visible: model.repliesExpanded

                                        ColumnLayout {
                                            id: vpSubReplyLayout
                                            anchors.fill: parent
                                            anchors.margins: 8
                                            spacing: 8
                                        property var subReplies: JSON.parse(model.repliesJson || "[]") || []
                                        // 楼中楼"回复 @xxx"前缀切分的候选用户名：
                                        // 根评论作者 + 已加载子评论作者（未加载页/已删评论
                                        // 的作者不在集合内，切分回退冒号启发式）
                                        property var replyCandidates: {
                                            var names = [model.uname]
                                            for (var i = 0; i < subReplies.length; i++) {
                                                if (subReplies[i].uname) names.push(subReplies[i].uname)
                                            }
                                            return names
                                        }

                                        Repeater {
                                            model: parent.subReplies

                                            RowLayout {
                                                id: subReplyRow
                                        Layout.fillWidth: true
                                        spacing: 8

                                                // 右键"命中归属"标记：这条行比外层卡片更靠近
                                                // 落点，所以 commentMetaAt() 往上找时会先撞到它
                                                // —— 楼中楼的右键菜单因此拿到的是子评论自己的
                                                // 内容。（不需要单独的 TapHandler：卡片上那一个
                                                //   就够了，两个重叠 Handler 谁拿到 tap 由 Qt
                                                //   投递顺序决定。）
                                                property var commentMeta: pageRoot.commentMetaOf(modelData.content, modelData.rpid)

                                                // 子评论头像可点击：打开评论作者的用户主页
                                                Item {
                                                    implicitWidth: 28
                                                    implicitHeight: 28
                                                    Layout.alignment: Qt.AlignTop

                                                    AvatarWithPendant {
                                                        anchors.fill: parent
                                                        face: modelData.face || ""
                                                        pendantImage: modelData.pendantImage || ""
                                                        avatarSize: 28
                                                        verifyType: modelData.verifyType !== undefined ? modelData.verifyType : -1
                                                        isVip: modelData.isVip === true
                                                        hasCollect: modelData.hasCollect === true
                                                        placeholderText: "?"
                                                    }

                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.ArrowCursor
                                                        onClicked: pageRoot.openCommentUserPage(modelData.mid, modelData.uname, modelData.face)
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 2

                                                    Row {
                                                        spacing: 4

                                                        FluText {
                                                            text: modelData.uname || ""
                                                            font: FluTextStyle.Caption
                                                            color: modelData.isVip ? "#FB7299" : FluTheme.fontSecondaryColor
                                                            anchors.verticalCenter: parent.verticalCenter

                                                            MouseArea {
                                                                anchors.fill: parent
                                                                cursorShape: Qt.ArrowCursor
                                                                onClicked: pageRoot.openCommentUserPage(modelData.mid, modelData.uname, modelData.face)
                                                            }
                                                        }

                                                        Image {
                                                            source: pageRoot.levelIconSource(modelData.level, modelData.isSeniorMember === true)
                                                            width: 32
                                                            height: 16
                                                            sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
                                                            fillMode: Image.PreserveAspectFit
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            visible: modelData.level > 0
                                                            asynchronous: true
                                                        }

                                                        // 粉丝勋章（与 UP 标签同显，理由同上）
                                                        CommentMedal {
                                                            medalName: modelData.medalName || ""
                                                            medalLevel: modelData.medalLevel || 0
                                                            bgColorHex: modelData.medalBgColor || ""
                                                            nameColorHex: modelData.medalNameColor || ""
                                                            levelColorHex: modelData.medalLevelColor || ""
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            visible: medalLevel > 0
                                                        }

                                                        Image {
                                                            source: "qrc:/BiliQt/icons/level/user-up.svg"
                                                            width: 32
                                                            height: 16
                                                            sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
                                                            fillMode: Image.PreserveAspectFit
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            visible: pageRoot.isUpAuthor(modelData.mid)
                                                            asynchronous: true
                                                        }
                                                    }

                                                    // 发布时间 / IP 归属地：移到回复用户名下方。
                                                    // 文本格式沿用原操作栏，只换位置。
                                                    RowLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 8

                                                        FluText {
                                                            text: GlobalState.formatCommentTime(modelData.ctime)
                                                            font: FluTextStyle.Caption
                                                            color: FluTheme.fontSecondaryColor
                                                            Layout.alignment: Qt.AlignVCenter
                                                        }

                                                        FluText {
                                                            text: modelData.ipLocation || ""
                                                            font: FluTextStyle.Caption
                                                            color: FluTheme.fontSecondaryColor
                                                            Layout.alignment: Qt.AlignVCenter
                                                            visible: modelData.ipLocation && modelData.ipLocation !== ""
                                                        }
                                                    }

                                                    CommentRichText {
                                                        // 候选用户名 = 根评论作者 + 已加载子评论作者（用于
                                                        // "回复 @xxx" 前缀的精确切分，见 splitReplyPrefix）
                                                        segments: pageRoot.commentSegmentsOf(modelData.content, modelData.emotes, true, pageRoot.jumpInfosOf(modelData),
                                                                                             parent.parent.parent.replyCandidates, pageRoot.atMidMapOf(modelData))
                                                        bodyFont: FluTextStyle.Body
                                                        bodyColor: FluTheme.fontPrimaryColor
                                                        Layout.fillWidth: true
                                                        Layout.preferredWidth: 0
                                                        Layout.topMargin: 8
                                                        onLinkActivated: function(link) {
                                                            // 时间戳：本页有播放器上下文，跳转进度
                                                            //（是否可点已在格式化阶段按"数字边界 + 不超时长"校验过）
                                                            if (link.indexOf("timestamp:") === 0) {
                                                                pageRoot.doSeek(parseInt(link.substring("timestamp:".length), 10))
                                                            } else if (!GlobalState.openCommentLink(link, App)) {
                                                                // App 必须显式传入：GlobalState 是 pragma Singleton，
                                                                // 内部解析不到 main.cpp 的上下文属性 App
                                                                console.warn("[VideoPlayerPage] 未识别的评论链接:", link)
                                                            }
                                                        }
                                                    }

                                                    Grid {
                                                        Layout.topMargin: 4
                                                        Layout.fillWidth: true
                                                        property int imageCount: pageRoot.commentPicCount(modelData.pictures)
                                                        columns: pageRoot.commentGridColumns(imageCount)
                                                        rowSpacing: pageRoot.commentImageSpacing
                                                        columnSpacing: pageRoot.commentImageSpacing

                                                        Repeater {
                                                            model: pageRoot.commentPicCount(modelData.pictures)

                                                            Rectangle {
                                                                id: replyImageContainer
                                                                property var pic: pageRoot.commentPicAt(modelData.pictures, index)
                                                                property int picCount: pageRoot.commentPicCount(modelData.pictures)
                                                                property bool isSinglePic: picCount === 1
                                                                // 接口没给 img_width/img_height 时，用解码出来的真实宽高比回填
                                                                property real decodedRatio: 0
                                                                property real picRatio: {
                                                                    if (pic.width > 0 && pic.height > 0)
                                                                        return pic.height / pic.width
                                                                    if (decodedRatio > 0)
                                                                        return decodedRatio
                                                                    return 0
                                                                }
                                                                property bool isLongPic: picRatio > pageRoot.commentImageMaxRatio
                                                                property size cellSize: pageRoot.commentCellSize(commentItemLayout.width - 48,
                                                                                                                picCount, pic.width, picRatio)

                                                                width: cellSize.width
                                                                height: cellSize.height
                                                                radius: 6
                                                                color: FluTheme.frameColor
                                                                clip: true
                                                                visible: pic.imgSrc && pic.imgSrc !== ""
                                                                layer.enabled: true
                                                                layer.samples: 4
                                                                layer.smooth: true
                                                                layer.effect: MultiEffect {
                                                                    maskEnabled: true
                                                                    maskSource: ShaderEffectSource {
                                                                        sourceItem: Rectangle {
                                                                            width: replyImageContainer.width
                                                                            height: replyImageContainer.height
                                                                            radius: replyImageContainer.radius
                                                                            color: "black"
                                                                        }
                                                                        hideSource: true
                                                                        live: true
                                                                    }
                                                                }

                                                                Loader {
                                                                    anchors.fill: parent
                                                                    sourceComponent: pic.isAnimated ? replyAnimatedImageComponent : replyStaticImageComponent
                                                                }

                                                                Component {
                                                                    id: replyStaticImageComponent
                                                                    AppImage {
                                                                        anchors.fill: parent
                                                                        // 单图（非长图）取原比例图不裁；其余（多图任意 / 单图长图）都让 CDN 按容器比例裁
                                                                        source: GlobalState.fixImageUrl(pageRoot.commentThumbUrl(
                                                                                                                                        replyImageContainer.pic,
                                                                                                                                        replyImageContainer.width,
                                                                                                                                        replyImageContainer.height,
                                                                                                                                        !replyImageContainer.isSinglePic || replyImageContainer.isLongPic))
                                                                        fillMode: (replyImageContainer.isSinglePic && !replyImageContainer.isLongPic)
                                                                                  ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                                                                        verticalAlignment: replyImageContainer.isLongPic ? Image.AlignTop : Image.AlignVCenter
                                                                        asynchronous: true
                                                                        cache: true
                                                                        smooth: true
                                                                        // 缩略图是从 480/1080 缩下来的，开 mipmap 让缩小采样平滑，避免摩尔纹
                                                                        mipmap: true
                                                                        onSourceSizeChanged: {
                                                                            if (replyImageContainer.pic.width <= 0 && sourceSize.width > 0 && sourceSize.height > 0)
                                                                                replyImageContainer.decodedRatio = sourceSize.height / sourceSize.width
                                                                        }
                                                                    }
                                                                }

                                                                Component {
                                                                    id: replyAnimatedImageComponent
                                                                    AnimatedImage {
                                                                        anchors.fill: parent
                                                                        // 动图必须取原图，不能加任何 CDN 转换参数
                                                                        source: GlobalState.fixImageUrl(pageRoot.commentThumbUrl(
                                                                                                                                        replyImageContainer.pic,
                                                                                                                                        replyImageContainer.width,
                                                                                                                                        replyImageContainer.height,
                                                                                                                                        false))
                                                                        fillMode: (replyImageContainer.isSinglePic && !replyImageContainer.isLongPic)
                                                                                  ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                                                                        verticalAlignment: replyImageContainer.isLongPic ? Image.AlignTop : Image.AlignVCenter
                                                                        cache: true
                                                                        smooth: true
                                                                        playing: true
                                                                        onSourceSizeChanged: {
                                                                            if (replyImageContainer.pic.width <= 0 && sourceSize.width > 0 && sourceSize.height > 0)
                                                                                replyImageContainer.decodedRatio = sourceSize.height / sourceSize.width
                                                                        }
                                                                    }
                                                                }

                                                                // 长图角标：提示这张图只显示了顶部一截，点开可看完整
                                                                Rectangle {
                                                                    anchors.right: parent.right
                                                                    anchors.bottom: parent.bottom
                                                                    anchors.margins: 6
                                                                    width: replyLongTag.implicitWidth + 10
                                                                    height: replyLongTag.implicitHeight + 4
                                                                    radius: 4
                                                                    color: Qt.rgba(0, 0, 0, 0.55)
                                                                    visible: replyImageContainer.isLongPic

                                                                    FluText {
                                                                        id: replyLongTag
                                                                        anchors.centerIn: parent
                                                                        text: "长图"
                                                                        font: FluTextStyle.Caption
                                                                        color: "white"
                                                                    }
                                                                }

                                                                MouseArea {
                                                                    anchors.fill: parent
                                                                    // z:-1 垫底：让 FluImage 加载失败时的 Reload 按钮可点击
                                                                    z: -1
                                                                    cursorShape: Qt.ArrowCursor
                                                                    onClicked: {
                                                                        pageRoot.openCommentImagePreview(modelData.pictures, index)
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }

                                                    // 操作栏：时间/IP 已上移到回复用户名下方，最左两个
                                                    // 位置让给点赞/点踩，回复仍是第 3 个，弹性占位挪到末尾。
                                                    RowLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 16

                                                        FluTextButton {
                                                            font: FluTextStyle.Caption
                                                            textColor: modelData.action === 1 ? FluTheme.primaryColor : FluTheme.fontSecondaryColor
                                                            onClicked: {
                                                                if (modelData.rpid === "" || modelData.oid === "") return
                                                                if (!pageRoot.requireLogin()) return
                                                                var oldAction = modelData.action || 0
                                                                var newAction = oldAction === 1 ? 0 : 1
                                                                if (oldAction === 2) {
                                                                    CommentManager.hateComment(modelData.rpid, modelData.oid, 1, 0)
                                                                }
                                                                CommentManager.likeComment(modelData.rpid, modelData.oid, 1, newAction)
                                                                var list = JSON.parse(commentItem.parentModel.repliesJson || "[]") || []
                                                                var idx = index
                                                                if (idx >= 0 && idx < list.length) {
                                                                    var item = Object.assign({}, list[idx])
                                                                    item.action = newAction
                                                                    if (newAction === 1) item.like = (item.like || 0) + 1
                                                                    else if (oldAction === 1) item.like = (item.like || 0) - 1
                                                                    var newList = list.slice()
                                                                    newList[idx] = item
                                                                    pageRoot.commentModel.setProperty(commentItem.commentIndex, "repliesJson", JSON.stringify(newList))
                                                                }
                                                            }
                                                            contentItem: RowLayout {
                                                                spacing: 4
                                                                IconFontIcon {
                                                                    name: "thumb-up"
                                                                    Layout.preferredWidth: 16
                                                                    Layout.preferredHeight: 16
                                                                    iconColor: modelData.action === 1 ? FluTheme.primaryColor : FluTheme.fontSecondaryColor
                                                                    Layout.alignment: Qt.AlignVCenter
                                                                }
                                                                FluText {
                                                                    text: GlobalState.formatNumber(modelData.like)
                                                                    font: FluTextStyle.Caption
                                                                    color: modelData.action === 1 ? FluTheme.primaryColor : FluTheme.fontSecondaryColor
                                                                    Layout.alignment: Qt.AlignVCenter
                                                                }
                                                            }
                                                        }

                                                        FluTextButton {
                                                            font: FluTextStyle.Caption
                                                            textColor: modelData.action === 2 ? FluTheme.primaryColor : FluTheme.fontSecondaryColor
                                                            onClicked: {
                                                                if (modelData.rpid === "" || modelData.oid === "") return
                                                                if (!pageRoot.requireLogin()) return
                                                                var oldAction = modelData.action || 0
                                                                var newAction = oldAction === 2 ? 0 : 2
                                                                if (oldAction === 1) {
                                                                    CommentManager.likeComment(modelData.rpid, modelData.oid, 1, 0)
                                                                }
                                                                CommentManager.hateComment(modelData.rpid, modelData.oid, 1, newAction === 2 ? 1 : 0)
                                                                var list = JSON.parse(commentItem.parentModel.repliesJson || "[]") || []
                                                                var idx = index
                                                                if (idx >= 0 && idx < list.length) {
                                                                    var item = Object.assign({}, list[idx])
                                                                    item.action = newAction
                                                                    if (oldAction === 1) item.like = (item.like || 0) - 1
                                                                    var newList = list.slice()
                                                                    newList[idx] = item
                                                                    pageRoot.commentModel.setProperty(commentItem.commentIndex, "repliesJson", JSON.stringify(newList))
                                                                }
                                                            }
                                                            contentItem: RowLayout {
                                                                spacing: 0
                                                                IconFontIcon {
                                                                    name: "thumb-down"
                                                                    Layout.preferredWidth: 16
                                                                    Layout.preferredHeight: 16
                                                                    iconColor: modelData.action === 2 ? FluTheme.primaryColor : FluTheme.fontSecondaryColor
                                                                    Layout.alignment: Qt.AlignVCenter
                                                                }
                                                            }
                                                        }

                                                        FluTextButton {
                                                            text: "回复"
                                                            font: FluTextStyle.Caption
                                                            textColor: FluTheme.fontSecondaryColor
                                                            onClicked: {
                                                                if (!pageRoot.requireLogin()) return
                                                                pageRoot.replyRpid = modelData.rpid || ""
                                                                pageRoot.replyRootRpid = commentItem.parentModel.rpid || ""
                                                                pageRoot.replyToUser = modelData.uname || ""
                                                                // 点击回复即聚焦输入框，用户可直接输入
                                                                commentInput.forceActiveFocus()
                                                            }
                                                        }

                                                        // 楼中楼同样有 up_action.like
                                                        FluText {
                                                            Layout.alignment: Qt.AlignVCenter
                                                            Layout.leftMargin: 8
                                                            visible: modelData.upLiked === true
                                                            text: "UP主觉得很赞"
                                                            font: FluTextStyle.Caption
                                                            color: "#00AEEC"
                                                        }

                                                        Item { Layout.fillWidth: true }
                                                    }
                                                }
                                                    }
                                                }

                                                FluPaginationNoArrow {
                                                    Layout.topMargin: 8
                                                    Layout.alignment: Qt.AlignHCenter
                                                    visible: model.repliesExpanded && (model.count || 0) > 10
                                                    itemCount: model.count || 0
                                                    pageSize: 10
                                                    pageCurrent: model.repliesPage || 1
                                                    useTotalPages: true
                                                    totalPages: Math.ceil((model.count || 0) / 10)
                                                    onRequestPage: function (page, count) {
                                                        pageRoot.commentModel.setProperty(index, "repliesPage", page)
                                                        commentFlickable.contentY = commentItem.y
                                                        CommentManager.getSubComments(model.aid, model.rpid, page, count)
                                                    }
                                                }

                                                FluTextButton {
                                                    Layout.alignment: Qt.AlignHCenter
                                                    text: "收起回复"
                                                    font: FluTextStyle.Caption
                                                    textColor: "#00A1D6"
                                                    topPadding: 0
                                                    bottomPadding: 0
                                                    visible: model.repliesExpanded
                                                    onClicked: {
                                                        pageRoot.commentModel.setProperty(index, "repliesExpanded", false)
                                                        pageRoot.commentModel.setProperty(index, "repliesPage", 1)
                                                        commentFlickable.contentY = commentItem.y
                                                    }
                                                }
                                            }
                                        }
                                    }

                                        // 个性装扮 - 评论卡片右上角背景
                                        // 垂直对齐：头像中心 = commentItem.top + ColumnLayout.topMargin(8) + 32/2 = +24
                                        //           装扮中心 = topMargin + CommentCardBg.height(54)/2 = topMargin + 27
                                        //           令两者相等 → topMargin = 8 + 16 - 27 = -3
                                        CommentCardBg {
                                            anchors.top: parent.top
                                            anchors.right: parent.right
                                            anchors.topMargin: -3
                                            anchors.rightMargin: 8
                                            cardbg: model.cardbg
                                        }

                                        FluDivider {
                                            anchors.bottom: parent.bottom
                                            width: parent.width
                                        }
                                    }
                                }

                                Item {
                                    width: parent.width
                                    height: 12
                                    visible: pageRoot.commentTotal > 0
                                }

                                FluPaginationSimple {
                                    width: parent.width
                                    visible: pageRoot.commentTotal > 0
                                    itemCount: pageRoot.commentTotal
                                    pageSize: 20
                                    pageCurrent: pageRoot.commentPage
                                    hasNextPage: pageRoot.commentHasNextPage
                                    onRequestPage: function (page) {
                                        pageRoot.loadCommentsPage(page, 20)
                                    }
                                }

                                FluText {
                                    width: parent.width
                                    // 空列表时才有意义：请求中「正在加载评论...」，请求结束
                                    // 仍为空才是「暂无评论」。原写法两分支都挂在 count === 0
                                    // 上、而 visible 也要求 count === 0 —— 后者永远取不到。
                                    text: pageRoot.commentLoading ? "正在加载评论..." : "暂无评论"
                                    font: FluTextStyle.Caption
                                    color: FluTheme.fontSecondaryColor
                                    horizontalAlignment: Text.AlignHCenter
                                    padding: 12
                                    visible: pageRoot.commentModel.count === 0
                                }
                            }
                        }

                        // 发布评论
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 40
                            spacing: 8

                            FluTextBox {
                                id: commentInput
                                Layout.fillWidth: true
                                placeholderText: pageRoot.replyToUser !== "" ? "回复 @" + pageRoot.replyToUser + "..." : "说点什么..."

                                // 与动态详情页的评论区保持一致（那边用的是
                                // CommentPanel，这里页面内联了一份，所以要单独补）：
                                //
                                // 1) 文本区：工字光标走应用级 override；
                                // 2) ✕ 那一带：压住 hover，避免 FluTextBoxBackground
                                //    切到 hovered 配色（就是"鼠标移上去多一层阴影"）。
                                //    官方示例里悬停是没有这个变化的，只有点击才变。
                                Item {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    anchors.right: parent.right
                                    anchors.rightMargin: parent.rightPadding

                                    HoverHandler {
                                        onHoveredChanged: App.setTextInputCursor(hovered)
                                    }
                                }

                                Item {
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    anchors.right: parent.right
                                    width: parent.rightPadding

                                    HoverHandler {
                                        onHoveredChanged: App.setUiArrowCursor(hovered)
                                    }
                                }
                            }

                            // 输入框右端：表情 / @（与动态详情页评论区同一个组件）
                            EmoteAtBar {
                                Layout.alignment: Qt.AlignVCenter
                                targetInput: commentInput
                                emoteBusiness: "reply"
                            }

                            FluTextButton {
                                text: "取消"
                                font: FluTextStyle.Caption
                                textColor: FluTheme.fontSecondaryColor
                                visible: pageRoot.replyToUser !== ""
                                onClicked: pageRoot.cancelReply()
                            }

                            FluButton {
                                text: "发布"
                                Layout.preferredWidth: 60
                                onClicked: {
                                    if (pageRoot.aid === "" || commentInput.text === "") return
                                    if (!pageRoot.requireLogin()) return
                                    var rootId = pageRoot.replyRootRpid
                                    var parentId = pageRoot.replyRpid
                                    CommentManager.sendComment(pageRoot.aid, commentInput.text, 1, rootId, parentId)
                                    commentInput.text = ""
                                    pageRoot.cancelReply()
                                }
                            }
                        }
                    }
                }

                // ---------- 分P页 ----------
                Loader {
                    id: pagesTabLoader
                    active: pageRoot.pagesModel.count > 1
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    sourceComponent: Component {
                        Flickable {
                            id: pagesFlickable
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            contentHeight: pageColumn.height + 16
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: FluScrollBar {}
                            
                            Column {
                                id: pageColumn
                                x: Theme.spacingSmall
                                y: Theme.spacingSmall
                                width: parent.width - Theme.pageMargins * 2 - Theme.scrollBarReserve
                                spacing: Theme.spacingSmall
                                
                                // 分P列表
                                Repeater {
                                    model: pageRoot.pagesModel
                                    
                                    Rectangle {
                                        width: parent.width
                                        height: 44
                                        radius: 4
                                        color: pageRoot.pageCurrentIndex === index 
                                               ? FluTheme.primaryColor
                                               : FluTheme.frameColor
                                        opacity: pageRoot.pageCurrentIndex === index ? 0.2 : 1.0
                                        border.color: pageRoot.pageCurrentIndex === index 
                                                      ? FluTheme.primaryColor 
                                                      : "transparent"
                                        border.width: pageRoot.pageCurrentIndex === index ? 2 : 0
                                        
                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: 8
                                            spacing: 8
                                            
                                            // 序号（番剧显示B站官方集数，普通分P显示顺序号）
                                            FluText {
                                                text: (model.epIndex || model.page).toString()
                                                font: pageRoot.pageCurrentIndex === index 
                                                      ? FluTextStyle.Body
                                                      : FluTextStyle.Caption
                                                color: pageRoot.pageCurrentIndex === index 
                                                       ? FluTheme.fontPrimaryColor
                                                       : FluTheme.fontSecondaryColor
                                                Layout.preferredWidth: 36
                                                horizontalAlignment: Text.AlignHCenter
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                            
                                            // 分P标题
                                            FluText {
                                                text: model.part || ("P" + model.page)
                                                font: pageRoot.pageCurrentIndex === index
                                                      ? FluTextStyle.Body
                                                      : FluTextStyle.Caption
                                                color: pageRoot.pageCurrentIndex === index
                                                       ? FluTheme.fontPrimaryColor
                                                       : FluTheme.fontSecondaryColor
                                                Layout.fillWidth: true
                                                verticalAlignment: Text.AlignVCenter
                                                elide: Text.ElideRight
                                            }

                                            // 官方角标（会员/限免/预告），右对齐
                                            FluText {
                                                visible: (model.badge || "") !== ""
                                                text: model.badge || ""
                                                font: FluTextStyle.Caption
                                                color: {
                                                    var b = model.badge || ""
                                                    if (b === "会员") return "#FA5157"   // 红
                                                    if (b === "限免") return "#FF9A2E"   // 橘
                                                    if (b === "预告") return "#00AEEC"   // 蓝
                                                    return FluTheme.fontSecondaryColor   // 其他标签灰色兜底
                                                }
                                                Layout.alignment: Qt.AlignVCenter
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                        }
                                        
                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: {
                                                var cid = model.cid
                                                var pageIdx = index
                                                
                                                // 使用统一的switchPage方法，与选集切换逻辑一致
                                                pageRoot.switchPage(cid, pageIdx)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------- 选集页 ----------
                Loader {
                    id: ugcEpisodesTabLoader
                    active: pageRoot.hasUgcSeason
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    sourceComponent: Component {
                        Flickable {
                            id: ugcEpisodesFlickable
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            contentHeight: episodeColumn.height + 16
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: FluScrollBar {}
                            
                            Column {
                                id: episodeColumn
                                x: Theme.spacingSmall
                                y: Theme.spacingSmall
                                width: parent.width - Theme.pageMargins * 2 - Theme.scrollBarReserve
                                spacing: Theme.spacingSmall
                                
                                // 合集标题
                                FluText {
                                    text: pageRoot.seasonTitle
                                    font: FluTextStyle.Body
                                    color: FluTheme.fontPrimaryColor
                                    visible: pageRoot.seasonTitle !== ""
                                }
                                
                                // 空状态提示
                                FluText {
                                    text: "暂无分集"
                                    font: FluTextStyle.Body
                                    color: FluTheme.fontSecondaryColor
                                    visible: pageRoot.episodesModel.count === 0
                                }
                                
                                // 分集列表
                                Repeater {
                                    model: pageRoot.episodesModel

                                    Rectangle {
                                        property int _delegateModelIndex: model.index  // 存储 model 索引，用于 scrollUgcEpisodesToCurrentIndex 精确定位（children 顺序不保证与 model 顺序一致）
                                        width: parent.width
                                        height: 44
                                        radius: 4
                                        color: pageRoot.seasonCurrentIndex === model.index 
                                               ? FluTheme.primaryColor
                                               : FluTheme.frameColor
                                        opacity: pageRoot.seasonCurrentIndex === model.index ? 0.2 : 1.0
                                        border.color: pageRoot.seasonCurrentIndex === model.index 
                                                      ? FluTheme.primaryColor 
                                                      : "transparent"
                                        border.width: pageRoot.seasonCurrentIndex === model.index ? 2 : 0
                                        
                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: 8
                                            spacing: 8
                                            
                                            // 序号
                                            FluText {
                                                text: (model.index + 1).toString()
                                                font: pageRoot.seasonCurrentIndex === model.index 
                                                      ? FluTextStyle.Body
                                                      : FluTextStyle.Caption
                                                color: pageRoot.seasonCurrentIndex === model.index 
                                                       ? FluTheme.fontPrimaryColor
                                                       : FluTheme.fontSecondaryColor
                                                Layout.preferredWidth: 30
                                                horizontalAlignment: Text.AlignHCenter
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                            
                                            // 标题
                                            FluText {
                                                Layout.fillWidth: true
                                                text: model.title || model.part || ""
                                                font: pageRoot.seasonCurrentIndex === model.index 
                                                      ? FluTextStyle.BodyStrong
                                                      : FluTextStyle.Body
                                                color: FluTheme.fontPrimaryColor
                                                elide: Text.ElideRight
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                            
                                            // 时长
                                            FluText {
                                                text: model.duration > 0 ? pageRoot.formatDuration(model.duration) : ""
                                                font: FluTextStyle.Caption
                                                color: FluTheme.fontSecondaryColor
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                        }
                                        
                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: {
                                                // 切换到指定分集
                                                if (pageRoot.cid !== model.cid) {
                                                    pageRoot.switchEpisode(model.aid, model.cid, model.bvid)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------- 推荐视频页 ----------
                Flickable {
                    id: recommendFlick
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentHeight: recommendGrid.height + 16
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: FluScrollBar {}

                    Grid {
                        id: recommendGrid
                        x: Theme.spacingSmall
                        y: Theme.spacingSmall
                        width: parent.width - Theme.pageMargins * 2 - Theme.scrollBarReserve
                        columns: 1
                        spacing: Theme.spacingMedium
                        rowSpacing: Theme.spacingMedium

                        Repeater {
                            model: pageRoot.recommendModel

                            VideoCard {
                                width: parent.width
                                bvid: model.bvid
                                title: model.title
                                cover: model.cover
                                author: model.author
                                views: model.views
                                danmakus: model.danmakus
                                duration: model.duration
                                pubDate: model.pubDate
                                badgeText: model.badgeText || ""
                                // 番剧推荐卡片专用
                                isBangumiCard: !!model.isBangumiCard
                                score: model.score || 0
                                followCount: model.followCount || ""
                                updateInfo: model.updateInfo || ""
                                seasonId: model.seasonId || ""
                                epId: model.epId || ""
                                // 去掉旧的外层 MouseArea（点击事件已内置在 VideoCard 内，会根据 isBangumiCard 自动切换 App.openVideo / App.openBangumi）
                                // 悬停保持普通箭头光标：用户要求播放页右侧推荐/投稿卡片不显示手指
                                pointingCursor: false
                            }
                        }
                    }
                }

                // ---------- UP主投稿页 ----------
                Flickable {
                    id: upVideoFlick
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    contentHeight: upVideoColumn.height + 16
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: FluScrollBar {}

                    Column {
                        id: upVideoColumn
                        x: Theme.spacingSmall
                        y: Theme.spacingSmall
                        width: parent.width - Theme.pageMargins * 2 - Theme.scrollBarReserve
                        spacing: Theme.spacingMedium

                        Grid {
                            id: upVideoGrid
                            width: parent.width
                            columns: 1
                            spacing: Theme.spacingMedium
                            rowSpacing: Theme.spacingMedium

                            Repeater {
                                model: pageRoot.uploadModel

                                VideoCard {
                                    width: parent.width
                                    bvid: model.bvid
                                    title: model.title
                                    cover: model.cover
                                    author: model.author
                                    views: model.views
                                    danmakus: model.danmakus
                                    duration: model.duration
                                    pubDate: model.pubDate
                                    badgeText: model.badgeText || ""
                                    // 悬停保持普通箭头光标：用户要求播放页右侧推荐/投稿卡片不显示手指
                                    pointingCursor: false
                                }
                            }
                        }

                        FluPaginationNoArrow {
                            width: parent.width
                            visible: pageRoot.uploadTotalPages > 1
                            useTotalPages: true
                            totalPages: pageRoot.uploadTotalPages
                            pageSize: 20
                            pageCurrent: pageRoot.uploadPage
                            onRequestPage: function (page, count) {
                                // 翻页后回到列表顶部：用户通常滚到列表底部才点页码，
                                // 不归零的话新一页会继承旧的 contentY，停在半截处，
                                // 看起来像"没翻页"。内容随后异步替换，contentY 保持在 0。
                                upVideoFlick.contentY = 0
                                pageRoot.loadUploadsPage(page, count)
                            }
                        }
                    }
                }
            }
        }
    }

    // 评论图片全屏预览
    Rectangle {
        id: commentImagePreviewOverlay
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.9)
        visible: pageRoot.commentImagePreviewVisible
        z: 100

        // 预览层的鼠标交互：左键单击关闭、右键弹菜单。
        // 图片本身那一块由 ImageViewer 自己的左键 MouseArea 接管（拖动平移），
        // 那块区域里的「单击关闭」由 ImageViewer 的 clicked() 补上（见下）；
        // 右键 ImageViewer 不接收，会落回这里。
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton)
                    previewMenu.openAt(mouse.x, mouse.y)
                else
                    pageRoot.closeCommentImagePreview()
                mouse.accepted = true
            }
        }

        ImageViewer {
            id: previewImageViewer
            anchors.centerIn: parent
            width: parent.width - 80
            height: parent.height - 80
            source: pageRoot.previewCurrentImageSource()
            animated: pageRoot.previewCurrentImageIsAnimated()
            // 左键单击（未拖动）＝ 关闭预览；放大后的拖动平移不会走到这里
            onClicked: pageRoot.closeCommentImagePreview()
        }

        // 右键菜单：复制图片 / 下载图片 / 重置缩放
        ImagePreviewMenu {
            id: previewMenu
            imageUrl: pageRoot.previewCurrentImageSource()
            zoomed: previewImageViewer.zoomed
            notifyBar: pageInfoBar
            onResetZoomRequested: previewImageViewer.reset()
        }

        // 关闭按钮
        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 16
            width: 40
            height: 40
            radius: 20
            color: Qt.rgba(1, 1, 1, 0.15)

            Text {
                anchors.centerIn: parent
                text: "×"
                color: "white"
                font.pixelSize: 24
            }

            MouseArea {
                anchors.fill: parent
                onClicked: pageRoot.closeCommentImagePreview()
            }
        }

        // 左切换按钮
        Rectangle {
            visible: pageRoot.commentPicCount(pageRoot.commentPreviewImages) > 1
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 16
            width: 44
            height: 44
            radius: 22
            color: Qt.rgba(1, 1, 1, 0.15)

            Text {
                anchors.centerIn: parent
                text: "‹"
                color: "white"
                font.pixelSize: 28
            }

            MouseArea {
                anchors.fill: parent
                onClicked: pageRoot.previewPrevImage()
            }
        }

        // 右切换按钮
        Rectangle {
            visible: pageRoot.commentPicCount(pageRoot.commentPreviewImages) > 1
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 16
            width: 44
            height: 44
            radius: 22
            color: Qt.rgba(1, 1, 1, 0.15)

            Text {
                anchors.centerIn: parent
                text: "›"
                color: "white"
                font.pixelSize: 28
            }

            MouseArea {
                anchors.fill: parent
                onClicked: pageRoot.previewNextImage()
            }
        }

        // 图片计数
        Text {
            visible: pageRoot.commentPicCount(pageRoot.commentPreviewImages) > 1
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottomMargin: 24
            text: (pageRoot.commentPreviewIndex + 1) + " / " + pageRoot.commentPicCount(pageRoot.commentPreviewImages)
            color: "white"
            font.pixelSize: 14
        }
    }

    // ========== 小窗播放 UI 层（单窗口变身方案）==========
    // 主窗口自身变身为置顶小窗（App.enterMiniPlayerMode），本层与播放器/
    // 弹幕层一起 reparent 到 main.qml 的 miniPlayerHost（同窗口，无渲染
    // 上下文重建）。窗口边缘 8px 由 FluFrameless 的原生 WM_NCHITTEST 提供
    // 缩放（与常规窗口边框同路径），无需自绘缩放手柄；拖动视频区移动窗口
    Item {
        id: miniUiRoot
        visible: false
        // 挂到 miniPlayerHost 后填满整个窗口；未挂载时填满页面（不可见）
        anchors.fill: parent

        // 鼠标交互：右键退出小窗、左键播放/暂停、移动唤出迷你控制栏、
        // 按住拖动移动窗口（小窗无标题栏，以拖视频区代替）
        MouseArea {
            id: miniMouseArea
            anchors.fill: parent
            z: 2
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            // 合成 hover 事件过滤：定时器把控制栏藏在静止光标下方时，Qt 会向
            // 重新成为悬停目标的本区域合成一条坐标不变的 hover 移动事件。
            // 不过滤会形成"定时器隐藏→合成事件立即唤出→3s 再隐藏"的循环，
            // 表现为控制栏常亮不隐藏。真实移动坐标必然变化，同坐标事件对
            // 活动检测无意义，直接忽略。（主窗口控制栏是点击切换模式，
            // 移动不唤出，故无此问题）
            property point _lastHoverPos: Qt.point(-99999, -99999)
            // 拖动移动窗口（系统原生）：左键按住位移超过 4px 判定为拖拽，
            // 交给系统原生移动循环（startSystemMove → SC_MOVE 模态循环）。
            // 判定按住的按键必须用 mouse.buttons（复数）——move 事件中
            // mouse.button 恒为 NoButton（只在 press/release/click 有效），
            // 上一版误用 mouse.button 导致判定永不成立：窗口拖不动、
            // 松手还触发播放/暂停。
            // 系统模态循环会吞掉后续 move/release 事件（Qt 不再收到释放）：
            // 拖动后 _winDragging 保持 true 至下次 onPressed 复位；
            // 若 release 意外送达触发 click，也由 _winDragging 拦截
            property bool _winDragging: false
            property point _pressItem
            onPressed: (mouse) => {
                _pressItem = Qt.point(mouse.x, mouse.y)
                _winDragging = false
            }
            onPositionChanged: (mouse) => {
                if (pressed && !_winDragging
                    && (mouse.buttons & Qt.LeftButton)
                    && (Math.abs(mouse.x - _pressItem.x) > 4
                        || Math.abs(mouse.y - _pressItem.y) > 4)) {
                    _winDragging = true
                    App.startSystemMove()
                }
                if (_winDragging)
                    return
                if (mouse.x === _lastHoverPos.x && mouse.y === _lastHoverPos.y)
                    return
                _lastHoverPos = Qt.point(mouse.x, mouse.y)
                pageRoot.playerMouseActivity()   // 复用指针自动隐藏逻辑
                miniControlBar.visible = true
                miniHideTimer.restart()
            }
            onCanceled: _winDragging = false
            onExited: {
                _lastHoverPos = Qt.point(-99999, -99999)   // 离窗重置：重进首事件必坐标不同
                pageRoot.cursorHidden = false
                hideCursorTimer.stop()
                // 不在此隐藏控制栏：控制栏出现在光标下方时其 MouseArea（z 更高）
                // 会抢占悬停并触发本 handler，立即隐藏会与"移动唤出"形成
                // 可见性闪烁循环。与主窗口播放区 onExited 模式一致：控制栏
                // 只由 miniHideTimer 3 秒静止超时隐藏。
            }
            onClicked: (mouse) => {
                if (_winDragging) {   // 拖拽收尾：吞掉点击，不触发播放/暂停
                    _winDragging = false
                    return
                }
                if (mouse.button === Qt.RightButton) {
                    pageRoot.exitMiniWindow()
                } else {
                    pageRoot.miniTogglePlay()
                }
            }
        }

        Timer {
            id: miniHideTimer
            interval: 3000
            // 无条件隐藏（原语义）：3 秒静止后隐藏。恢复需要真实鼠标移动
            // （同坐标合成事件已被 miniMouseArea 过滤，不会立即唤出）
            onTriggered: miniControlBar.visible = false
        }

        // 迷你控制栏：播放/暂停 + 进度 + 退出小窗（悬停/移动时显示）
        Rectangle {
            id: miniControlBar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 40
            z: 3
            visible: false
            color: "#B3000000"

            // 悬停在控制栏上时保持显示
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onPositionChanged: {
                    pageRoot.playerMouseActivity()
                    miniHideTimer.restart()
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 6

                FluIconButton {
                    iconSource: mpvPlayer.playing ? FluentIcons.Pause : FluentIcons.Play
                    iconSize: 16
                    iconColor: "#FFFFFF"
                    onClicked: pageRoot.miniTogglePlay()
                }

                FluSlider {
                    id: miniSlider
                    Layout.fillWidth: true
                    from: 0
                    to: mpvPlayer.duration > 0 ? mpvPlayer.duration : (pageRoot.videoDuration > 0 ? pageRoot.videoDuration * 1000 : 1)
                    // 与主进度条同策略：锁定显示值防回弹（见 progressSlider 注释）
                    value: pageRoot.displayPositionMs
                    text: pageRoot.formatDuration(Math.floor(value / 1000))
                    // 与主进度条同策略：防抖后再 seek（见 progressSlider 注释）
                    onMoved: {
                        pageRoot._seekPendingMs = value
                        pageRoot._seekDisplayMs = value
                        seekDisplayRelease.ticks = 0
                        seekDebounce.restart()
                    }
                }

                FluText {
                    text: pageRoot.formatDuration(Math.floor(pageRoot.displayPositionMs / 1000))
                          + " / "
                          + pageRoot.formatDuration(mpvPlayer.duration > 0 ? Math.floor(mpvPlayer.duration / 1000)
                                : (pageRoot.videoDuration > 0 ? pageRoot.videoDuration : 0))
                    color: "#FFFFFF"
                    font.pixelSize: 11
                    Layout.alignment: Qt.AlignVCenter
                }

                // 退出小窗（图标与主控制栏小窗键一致）
                FluIconButton {
                    iconSource: FluentIcons.ClosePane
                    iconSize: 16
                    iconColor: "#FFFFFF"
                    onClicked: pageRoot.exitMiniWindow()
                }
            }
        }
    }

    // ===== 视频简介面板（右侧抽屉）=====
    // 标题那行的 tooltip 只做预览（最多 12 行、超出省略）；完整简介在这里看：
    // 从右侧滑入、宽度盖住右侧栏，可纵向滚动，正文用只读 TextEdit
    //（selectByMouse + 中文右键菜单），支持选中与复制。
    FluSheet {
        id: descSheet
        // 标题带 BV 号，一眼确认是哪一支视频（番剧没有 bvid 时只显示标题）
        title: pageRoot.bvid !== "" ? ("视频简介 " + pageRoot.bvid) : "视频简介"
        // Right 模式下 size 表示**宽度**，由 applyDescSheetGeometry() 在 open 前
        // 算好；这里的初值只是兜底（FluSheet 自身的默认值是 278）
        size: 320

        // 圆角与客户端其它卡片统一（Theme.radiusMedium = 8）。
        // 只圆左侧两角：面板右边缘正好贴着窗口边，右上/右下若也圆，会露出下面的
        // 遮罩，看着像缺了一块。颜色/边框/阴影照抄 FluSheet 自带的那份。
        background: Rectangle {
            radius: Theme.radiusMedium
            topLeftRadius: Theme.radiusMedium
            bottomLeftRadius: Theme.radiusMedium
            topRightRadius: 0
            bottomRightRadius: 0
            border.width: 1
            border.color: FluTheme.dark
                          ? (Window.active ? Qt.rgba(55/255, 55/255, 55/255, 1)
                                           : Qt.rgba(45/255, 45/255, 45/255, 1))
                          : Qt.rgba(226/255, 229/255, 234/255, 1)
            color: FluTheme.dark
                   ? (Window.active ? Qt.rgba(38/255, 44/255, 54/255, 1)
                                    : Qt.rgba(39/255, 39/255, 39/255, 1))
                   : Qt.rgba(251/255, 251/255, 253/255, 1)
            // 阴影必须跟着圆角走：FluShadow 是按 radius 一层层画同心圆角矩形的
            // （radius + index、margins -index），传 0 就是直角——背景圆角之后，
            // 圆角外侧就会露出阴影的直角，暗色主题下特别明显。
            // 它只有单一 radius、不能分角，但右侧那两角的阴影本来就落在窗口外，
            // 看不见，所以这里按左侧的圆角值给即可。
            FluShadow { radius: Theme.radiusMedium }
        }

        // 自己搭 Flickable 而不是用 ScrollView：ScrollView 会把内容宽度按内容的
        // 单行自然宽度算，长简介容易带出横向尺寸问题；这里 contentWidth 直接钉成
        // 视口宽度，只允许纵向滚动。
        // 拖动选择不必担心被 Flickable 抢走：鼠标按下事件先派发给最上层的
        // TextEdit（descBody），它接受后 Flickable 就收不到，拖选正常；滚动交给
        // 滚轮和右侧滚动条。
        Flickable {
            id: descFlick
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 8
            anchors.topMargin: 8
            anchors.bottomMargin: 16
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: descBody.height
            ScrollBar.vertical: FluScrollBar { policy: ScrollBar.AsNeeded }

            // 宽度减掉滚动条预留（12），不依赖"可用宽度"变化：
            // AsNeeded 滚动条出现/消失会改变可用宽度，进而触发文本重排、
            // 高度变化，容易来回抖动。
            // 这里不用 FluentUI 的 FluCopyableText：它内部右键弹的是 FluTextBoxMenu，
            // 四项文案写死成 qsTr("Cut"/"Copy"/"Paste"/"Select All")，项目没加载
            // FluentUI 的中文翻译，实际显示英文；而运行时加载的是 Qt kit 里预编译的
            // FluentUI QML 模块（仓库 FluentUI-main/ 只是未跟踪的源码参考，改它不生效）。
            // 于是照搬它的只读 / 可选中样式，右键菜单换成中文「复制」「全选」。
            // 只读文本下剪切、粘贴原本就不显示，所以菜单只留这两项。
            TextEdit {
                id: descBody
                width: descFlick.width - 12
                text: pageRoot.description !== "" ? pageRoot.description : "暂无简介"
                wrapMode: TextEdit.Wrap
                font: FluTextStyle.Body
                color: FluTheme.fontPrimaryColor
                readOnly: true
                selectByMouse: true
                selectedTextColor: color
                selectionColor: Qt.rgba(FluTheme.primaryColor.r,
                                        FluTheme.primaryColor.g,
                                        FluTheme.primaryColor.b, 0.5)
                activeFocusOnTab: false
                activeFocusOnPress: false
                // 菜单弹出可能抢焦点；TextEdit 默认失焦即清选区，会让「复制」失效，
                // 所以保持选区（FluentUI 原组件靠 forceActiveFocus 绕开，这里更直接）
                persistentSelection: true
                renderType: FluTheme.nativeText ? Text.NativeRendering : Text.QtRendering
                padding: 0
                leftPadding: 0
                rightPadding: 0
                topPadding: 0
                bottomPadding: 0

                // 只接右键：左键事件链完全不碰，拖选与滚轮滚动照旧（与
                // FluCopyableText 内部那只 MouseArea 同样的做法）。
                // 右键默认被本 MouseArea 消费，TextEdit 不会因此清掉已有选区。
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.IBeamCursor
                    acceptedButtons: Qt.RightButton
                    onClicked: function(mouse) {
                        // 菜单声明在页面根级，用场景坐标换算，避免依赖 Popup 的隐式 parent
                        var scene = descBody.mapToItem(null, mouse.x, mouse.y)
                        var p = descMenu.parent.mapFromItem(null, scene.x, scene.y)
                        descMenu.x = p.x
                        descMenu.y = p.y
                        descMenu.open()
                    }
                }
            }
        }
    }

    // ===== 视频简介正文的中文右键菜单 =====
    // 与评论区的右键菜单同一套用法：FluMenu 挂在页面根级，由 descBody 的
    // 右键 MouseArea 换算场景坐标后 open()；只读文本只保留「复制」「全选」。
    FluMenu {
        id: descMenu
        width: 120
        // 不抢焦点，避免打开瞬间把 descBody 的选区清掉
        focus: false
        FluMenuItem {
            text: "复制"
            visible: descBody.selectedText !== ""
            onTriggered: descBody.copy()
        }
        FluMenuItem {
            text: "全选"
            visible: descBody.text !== ""
            onTriggered: descBody.selectAll()
        }
    }

    // ===== 播放设置面板（右侧抽屉）=====
    // 与视频简介同一个抽屉模型（同样的位置、宽度、圆角与阴影），把原先分散的
    // 四个入口收进来：字幕、编解码、播放信息、弹幕设置。控制栏上不再单独占位，
    // 只留顶部一个设置键。
    // 分组照 B站官方设置面板：弹幕一组，播放行为/轨选择一组，视频信息单独一组。
    FluSheet {
        id: settingsSheet
        title: "设置"
        // Right 模式下 size 表示宽度，由 applyDrawerGeometry() 在 open 前算好
        size: 320
        // 抽屉关掉时顺手收掉「跳过类型」菜单：菜单挂在窗口 overlay 上，
        // 不受抽屉裁剪，不关会孤零零浮在播放器上
        onClosed: if (sponsorSkipMenu.opened) sponsorSkipMenu.close()

        // 下拉框是常驻实例：切视频、切编码、拿到新的字幕列表后不会自己跟着变，
        // 每次打开抽屉时统一同步一次
        function syncCombos() {
            subtitleCombo.syncIndex()
            codecCombo.syncIndex()
            audioQualityCombo.syncIndex()
        }

        // ===== 空降助手 · 提交片段（内联表单）=====
        // 状态放在抽屉自己身上：抽屉是常驻实例，收起再打开时输入框内容原样保留，
        // 不会把用户刚取的起点冲掉。只有换视频才调用 resetSponsorForm()。
        property int sponsorCategoryIndex: 0
        readonly property var _sbCategoryKeys: SponsorBlockManager.categories() || []
        readonly property string _sbCategory:
            (sponsorCategoryIndex >= 0 && sponsorCategoryIndex < _sbCategoryKeys.length)
            ? _sbCategoryKeys[sponsorCategoryIndex] : ""
        // 该分类实际提交的 actionType（skip / mute / full / poi），由 C++ 的
        // 分类约束表决定，界面不单独提供"行为"下拉
        readonly property string _sbAction: SponsorBlockManager.defaultAction(_sbCategory)
        readonly property bool _sbFull: _sbAction === "full"
        readonly property bool _sbPoi: _sbAction === "poi"

        property bool _sbBusy: false
        property string _sbError: ""
        // 提交前的本地提示（不阻止提交）：区间与已有标注重叠时，服务端往往
        // 会判重复/非法，提前告诉用户重叠的是哪一条，省得猜
        property string _sbHint: ""
        property int _sbCooldown: 0
        // 用户是否动过起止时间。只有没动过时，打开抽屉才会用当前播放位置
        // 预填结束时间；动过就一律不碰，避免把用户刚取的值冲掉
        property bool _sbFormTouched: false

        function sponsorCategoryLabel(key) {
            switch (key) {
            case "sponsor": return "恰饭"
            case "selfpromo": return "自我推广"
            case "exclusive_access": return "品牌合作"
            case "interaction": return "互动提醒"
            case "poi_highlight": return "高能点"
            case "intro": return "片头"
            case "outro": return "片尾"
            case "preview": return "预告"
            case "padding": return "黑屏填充"
            case "filler": return "无意义内容"
            case "music_offtopic": return "非音乐部分"
            case "jumpscare": return "惊吓"
            default: return key
            }
        }

        // "90" / "1:30" / "01:02:03" → 秒；非法返回 NaN
        function sponsorParseTime(text) {
            var t = String(text).trim()
            if (t === "") return NaN
            var parts = t.split(":")
            if (parts.length > 3) return NaN
            var sec = 0
            for (var i = 0; i < parts.length; ++i) {
                var p = parts[i].trim()
                if (!/^\d+$/.test(p)) return NaN
                sec = sec * 60 + Number(p)
            }
            return sec
        }

        // 分类切换后按 actionType 调整时间框：
        //   full → 整段（0 ~ 总时长，两个框都禁用）
        //   poi  → 时间点（结束框禁用，提交时 end = start）
        function applySponsorCategoryDefaults() {
            if (_sbFull) {
                sponsorStartField.text = "00:00"
                sponsorEndField.text = pageRoot.formatDuration(Math.floor(mpvPlayer.duration / 1000))
            } else if (_sbPoi) {
                sponsorEndField.text = sponsorStartField.text
            }
        }

        // 换视频时清空表单（旧区间对新视频毫无意义，还可能误提交到别的视频上）。
        // 开始/结束统一填 "00:00"，不留"未填"占位 —— 两个框看起来一致，
        // 打开抽屉时再自动把结束补成当前播放位置
        function resetSponsorForm() {
            sponsorCategoryIndex = 0
            // 用户点过下拉后 currentIndex 的声明式绑定就被打断，
            // 只改 sponsorCategoryIndex 不会回写控件，这里显式同步一次
            if (sponsorCategoryCombo) sponsorCategoryCombo.currentIndex = 0
            sponsorStartField.text = "00:00"
            sponsorEndField.text = "00:00"
            _sbFormTouched = false
            _sbError = ""
            _sbHint = ""
            _sbCooldown = 0
        }

        // 打开抽屉时调用：只有用户还没动过起止时间，才用当前播放位置预填
        // 结束时间；动过就一律不碰 —— 这正是"关掉面板调进度再回来接着填"
        // 能成立的前提。
        // full（整段）分类的时间本来就不用填，也不预填
        function prepareSponsorForm() {
            if (SponsorBlockManager.available && pageRoot.bvid.indexOf("BV") === 0
                    && !_sbFormTouched && !_sbFull && mpvPlayer.position > 1000) {
                sponsorEndField.text =
                    pageRoot.formatDuration(Math.floor(mpvPlayer.position / 1000))
            }
        }

        function submitSponsorSegment() {
            if (_sbBusy || _sbCooldown > 0 || SponsorBlockManager.submitting) return

            if (pageRoot.bvid.indexOf("BV") !== 0) {
                _sbError = "仅支持普通投稿视频提交片段"
                return
            }
            // cid 必须带上：不传服务端会按第一 P 记账，多 P / 互动视频就记错位置
            if (pageRoot.cid === "") {
                _sbError = "视频信息未就绪，请稍候再试"
                return
            }
            // 时长必须真实（服务端拿它判断是否换源，误差 <2s）；传 0 最坏会让
            // 该视频已提交的片段被判成过期
            var durSec = mpvPlayer.duration > 0 ? mpvPlayer.duration / 1000
                                                : pageRoot.videoDuration
            if (!(durSec > 0)) {
                _sbError = "视频时长未就绪，请稍候再试"
                return
            }
            if (_sbCategory === "") {
                _sbError = "请选择片段分类"
                return
            }

            var s = sponsorParseTime(sponsorStartField.text)
            if (isNaN(s)) {
                _sbError = "开始时间格式不正确（支持 1:30 或 90）"
                return
            }
            var e = _sbPoi ? s : sponsorParseTime(sponsorEndField.text)
            if (isNaN(e)) {
                _sbError = "结束时间格式不正确（支持 1:30 或 90）"
                return
            }
            if (!_sbFull && !_sbPoi && e <= s) {
                _sbError = "结束时间必须大于开始时间"
                return
            }
            if (e > durSec + 0.5 || s > durSec + 0.5) {
                _sbError = "片段超出视频时长范围"
                return
            }
            if (_sbFull) {
                s = 0
                e = durSec
            }

            _sbError = ""
            _sbHint = ""
            // 与本地已知片段重叠时给个提示（仍然提交，由服务端判定：
            // 有些重合是合理的，比如同区间的"片头"和"恰饭"）
            var ov = pageRoot.sponsorOverlapOf(s, e)
            if (ov) {
                _sbHint = "提示：与已有片段重叠 —— " + pageRoot.sponsorCategoryName(ov.category)
                        + " " + pageRoot.formatDuration(Math.floor(ov.start))
                        + "-" + pageRoot.formatDuration(Math.floor(ov.end))
                        + "，服务端可能判为重复"
            }
            _sbBusy = true
            SponsorBlockManager.submitSegments(pageRoot.bvid, pageRoot.cid, durSec,
                                               [{ "start": s, "end": e,
                                                  "category": _sbCategory,
                                                  "actionType": _sbAction }])
        }

        // 提交结果（成功/失败都在这里收口，面板内显示错误，不弹窗）
        Connections {
            target: SponsorBlockManager
            function onSubmitFinished(ok, httpStatus, message, segments) {
                settingsSheet._sbBusy = false
                if (ok) {
                    // 只把 skip 类并入色带（静音/高光点混进去会被当跳过直接 seek）
                    var added = pageRoot.mergeSponsorSegments(segments)
                    if (added > 0)
                        pageInfoBar.showSuccess("已提交 " + added + " 个片段，已加入进度条色带")
                    else
                        pageInfoBar.showSuccess("已提交（静音/高光点类型不会自动跳过）")
                    // 提交成功后**不动**起止时间：保留用户刚填的那一段，
                    // 让"我提交的就是这个区间"一目了然。
                    // （之前会把两个框都改成片段结束时间，看着像被系统改写了；
                    //   最早还试过 00:00 + 空值，两个框不一致更让人困惑）
                    settingsSheet._sbHint = ""
                    return
                }
                settingsSheet._sbError = message
                // 429 是"等一下就好"，与 409（内容重复，等也没用）区分开
                if (httpStatus === 429)
                    settingsSheet._sbCooldown = 30
                console.warn("[SponsorBlock] submit failed, status:", httpStatus, message)
            }
        }

        Timer {
            interval: 1000
            repeat: true
            running: settingsSheet._sbCooldown > 0
            onTriggered: settingsSheet._sbCooldown -= 1
        }

        // 背景与视频简介抽屉完全一致：只圆左侧两角（右边缘贴着窗口边，
        // 右上/右下若也圆会露出下面的遮罩），阴影半径跟着圆角走
        background: Rectangle {
            radius: Theme.radiusMedium
            topLeftRadius: Theme.radiusMedium
            bottomLeftRadius: Theme.radiusMedium
            topRightRadius: 0
            bottomRightRadius: 0
            border.width: 1
            border.color: FluTheme.dark
                          ? (Window.active ? Qt.rgba(55/255, 55/255, 55/255, 1)
                                           : Qt.rgba(45/255, 45/255, 45/255, 1))
                          : Qt.rgba(226/255, 229/255, 234/255, 1)
            color: FluTheme.dark
                   ? (Window.active ? Qt.rgba(38/255, 44/255, 54/255, 1)
                                    : Qt.rgba(39/255, 39/255, 39/255, 1))
                   : Qt.rgba(251/255, 251/255, 253/255, 1)
            FluShadow { radius: Theme.radiusMedium }
        }

        Flickable {
            id: settingsFlick
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 8
            // 顶部留 12：第一条是分组分隔线，贴着头部的标题会显得粘在一起
            anchors.topMargin: 12
            anchors.bottomMargin: 16
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: settingsCol.implicitHeight
            ScrollBar.vertical: FluScrollBar { policy: ScrollBar.AsNeeded }

            ColumnLayout {
                id: settingsCol
                width: settingsFlick.width - 12
                spacing: 12

                // ---------- 弹幕 ----------
                // 分隔线放在分组标题**上方**：标题与它下面的各设置项属于同一组，
                // 线只负责和上一组隔开。原来线在标题下面，等于把标题孤立出去
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: FluTheme.dividerColor
                }

                FluText {
                    text: "弹幕"
                    font: FluTextStyle.Subtitle
                    color: FluTheme.fontPrimaryColor
                }

                // 弹幕总开关
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    FluText {
                        text: "显示弹幕"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }

                    FluToggleSwitch {
                        checked: pageRoot.danmakuEnabled
                        clickListener: function() { pageRoot.danmakuEnabled = !pageRoot.danmakuEnabled }
                    }
                }

                // 弹幕帧率限制（高刷屏节流档位；60Hz 屏不节流，禁用）
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    FluText {
                        text: "弹幕帧率限制"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        opacity: danmakuFpsCombo.enabled ? 1.0 : 0.4
                    }

                    FluComboBox {
                        id: danmakuFpsCombo
                        Layout.preferredWidth: 132
                        // 候选档位：严格低于当前屏幕刷新率的档位才有意义——
                        // 等于刷新率的档位与"不限制"功能等价（vsync 钳制渲染上限
                        // 即刷新率），一并过滤避免出现冗余选项。0 = 不限制
                        readonly property var optionValues: {
                            var refresh = pageRoot.screenRefreshRate
                            var vals = [60, 100, 120, 144].filter(
                                function(r) { return r < refresh - 1 })
                            vals.push(0)
                            return vals
                        }
                        // 60Hz 屏（≤63Hz）：本就不节流，禁用控件
                        enabled: pageRoot.screenRefreshRate > 63
                        model: optionValues.map(
                            function(v) { return v === 0 ? "不限制" : v + " fps" })
                        // 初始/换屏后同步选中项：保存值不在候选内
                        //（如 144 档换到 120Hz 屏）时回退到 60
                        function syncIndex() {
                            var idx = optionValues.indexOf(pageRoot.danmakuFpsLimit)
                            if (idx < 0)
                                idx = optionValues.indexOf(60)
                            currentIndex = idx >= 0 ? idx : 0
                        }
                        Component.onCompleted: syncIndex()
                        onOptionValuesChanged: syncIndex()
                        // 只响应真实用户选择（activated），模型重建引起的
                        // currentIndex 变化不写设置
                        onActivated: function(index) {
                            pageRoot.danmakuFpsLimit = optionValues[index]
                            FramePacer.setTargetRate(pageRoot.danmakuFpsLimit)
                            savePlayerSettings()
                        }
                    }
                }

                // 弹幕描边样式（对齐 B 站三档）
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    FluText {
                        text: "描边样式"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }

                    FluComboBox {
                        Layout.preferredWidth: 132
                        model: ["描边", "重墨", "45°投影"]
                        currentIndex: pageRoot.danmakuOutlineStyle
                        onActivated: function(index) {
                            pageRoot.danmakuOutlineStyle = index
                            savePlayerSettings()
                        }
                    }
                }

                // 弹幕大小
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    FluText {
                        text: "弹幕大小"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                    }

                    FluSlider {
                        Layout.fillWidth: true
                        from: 0.5
                        to: 2.0
                        stepSize: 0.1
                        value: pageRoot.danmakuSize
                        text: value.toFixed(1) + "x"
                        onValueChanged: pageRoot.danmakuSize = value
                    }
                }

                // 不透明度
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    FluText {
                        text: "不透明度"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                    }

                    FluSlider {
                        Layout.fillWidth: true
                        from: 0.1
                        to: 1.0
                        stepSize: 0.05
                        value: pageRoot.danmakuOpacity
                        text: Math.round(value * 100) + "%"
                        onValueChanged: pageRoot.danmakuOpacity = value
                    }
                }

                // 显示范围
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    FluText {
                        text: "显示范围"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                    }

                    FluRadioButtons {
                        orientation: Qt.Horizontal
                        currentIndex: pageRoot.danmakuRangeIndex
                        onCurrentIndexChanged: pageRoot.danmakuRangeIndex = currentIndex

                        FluRadioButton { text: "1/4屏" }
                        FluRadioButton { text: "半屏" }
                        FluRadioButton { text: "3/4屏" }
                        FluRadioButton { text: "全屏" }
                    }
                }

                // 弹幕速度
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    FluText {
                        text: "弹幕速度"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                    }

                    FluRadioButtons {
                        orientation: Qt.Horizontal
                        currentIndex: pageRoot.danmakuSpeedIndex
                        onCurrentIndexChanged: pageRoot.danmakuSpeedIndex = currentIndex

                        FluRadioButton { text: "慢" }
                        FluRadioButton { text: "中" }
                        FluRadioButton { text: "快" }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: FluTheme.dividerColor
                }

                // ---------- 空降助手 ----------
                // 与「弹幕」组同款：上面那条分隔线（上一组结束时画的）当作组的
                // 上边界，标题用 Subtitle 字号；组内所有设置项都归在这条线下面，
                // 末尾再补一条分隔线收口。bbs.conf 缺失时整组消失（功能不存在）
                FluText {
                    visible: SponsorBlockManager.available
                    text: "空降助手"
                    font: FluTextStyle.Subtitle
                    color: FluTheme.fontPrimaryColor
                }

                // 自动跳过：进入片段自动跳到结尾
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    visible: SponsorBlockManager.available

                    FluText {
                        text: "自动跳过"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }

                    FluToggleSwitch {
                        checked: pageRoot.sponsorEnabled
                        clickListener: function() {
                            pageRoot.sponsorEnabled = !pageRoot.sponsorEnabled
                            savePlayerSettings()
                        }
                    }

                    // 跳过类型：勾选哪些类别参与自动跳过。只影响"跳不跳"，
                    // 色带照常绘制 —— 取消勾选等于"这类内容我想自己看"
                    FluMenuBar {
                        id: sponsorSkipMenuBar
                        Layout.alignment: Qt.AlignVCenter
                        // 总开关关掉时整个菜单不可用（灰色、点不动），
                        // 否则用户会困惑"勾了类型却不跳"
                        enabled: pageRoot.sponsorEnabled
                        onEnabledChanged: {
                            if (!enabled && sponsorSkipMenu.opened)
                                sponsorSkipMenu.close()
                        }
                        // 抽屉有深/浅两套主题：文字与悬停色跟着主题走，
                        // 不能照抄控制栏那套写死的白色
                        delegate: FluMenuBarItem {
                            id: skipBarItem
                            // 总开关关掉时用三级文字色，让"点不动"看得出来
                            textColor: pageRoot.sponsorEnabled
                                       ? FluTheme.fontPrimaryColor
                                       : FluTheme.fontTertiaryColor
                            // FluMenuBarItem 用自定义的 disabled 控制可用性，
                            // 父级的 enabled 不会自动传下来，这里显式关联
                            disabled: !pageRoot.sponsorEnabled
                            background: Rectangle {
                                implicitWidth: 30
                                implicitHeight: 30
                                radius: 3
                                color: skipBarItem.pressed ? FluTheme.itemPressColor
                                       : (skipBarItem.highlighted ? FluTheme.itemHoverColor
                                                                  : "transparent")
                            }
                        }
                        FluMenu {
                            id: sponsorSkipMenu
                            title: "跳过类型"
                            width: 190
                            // 窗口变矮时（比如把播放器拉小）限制菜单高度，
                            // 否则 12 项会顶出窗口底部、下面几项点不到
                            height: Math.min(implicitHeight,
                                             (pageRoot.Window && pageRoot.Window.height > 0
                                              ? pageRoot.Window.height : 800) - 120)
                            // 覆盖模板的 contentItem：原版的 ListView 高度等于内容高度，
                            // 菜单被压矮后它不会滚（interactive 要"内容比窗口高"才为 true）。
                            // 这里改成"内容比自身高就能滚"，并常驻滚动条
                            contentItem: ListView {
                                implicitHeight: contentHeight
                                model: sponsorSkipMenu.contentModel
                                clip: true
                                interactive: contentHeight > height
                                boundsBehavior: Flickable.StopAtBounds
                                ScrollBar.vertical: FluScrollBar {
                                    policy: ScrollBar.AsNeeded
                                }
                            }
                            // 这里**不能**调 closePopups()：那会把设置抽屉本身关掉。
                            // 抽屉关闭时由 settingsSheet.onClosed 收掉这个菜单
                            Repeater {
                                model: SponsorBlockManager.categories()
                                FluMenuItem {
                                    text: settingsSheet.sponsorCategoryLabel(modelData)
                                    checkable: true
                                    checked: pageRoot.sponsorCategorySkippable(modelData)
                                    onTriggered: pageRoot.toggleSponsorSkipCategory(modelData)
                                }
                            }
                        }
                    }
                }

                // 提交片段：表单直接内联，不再另开抽屉。
                // 表单内容不随抽屉开合重置（只在换视频时清空）——用户常常
                // "播到开头取起点 → 收起面板 → 播到结尾 → 再打开取终点"。
                // 番剧假 bvid（bangumi_ 前缀）在社区服务器没有对应 videoID，
                // 整块不显示
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: SponsorBlockManager.available
                             && pageRoot.bvid.indexOf("BV") === 0

                    FluText {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        text: "标注当前视频的恰饭/片头等区间，提交后所有人都会自动跳过。"
                        font: FluTextStyle.Caption
                        color: FluTheme.fontSecondaryColor
                        wrapMode: Text.Wrap
                    }

                    // 分类（12 类；actionType 由分类自动决定，不单独选）
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        FluText {
                            text: "分类"
                            font: FluTextStyle.Body
                            color: FluTheme.fontPrimaryColor
                            Layout.fillWidth: true
                        }

                        FluComboBox {
                            id: sponsorCategoryCombo
                            Layout.preferredWidth: 150
                            model: {
                                var keys = SponsorBlockManager.categories() || []
                                var out = []
                                for (var i = 0; i < keys.length; ++i)
                                    out.push(settingsSheet.sponsorCategoryLabel(keys[i]))
                                return out
                            }
                            currentIndex: settingsSheet.sponsorCategoryIndex
                            onActivated: function(index) {
                                settingsSheet.sponsorCategoryIndex = index
                                settingsSheet._sbError = ""
                                settingsSheet.applySponsorCategoryDefaults()
                            }
                        }
                    }

                    // 起止时间：手输 mm:ss 或点「取当前」直接填播放位置
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        FluText {
                            text: "开始"
                            font: FluTextStyle.Body
                            color: FluTheme.fontPrimaryColor
                            Layout.fillWidth: true
                        }

                        FluTextBox {
                            id: sponsorStartField
                            Layout.preferredWidth: 88
                            placeholderText: "0:00"
                            disabled: settingsSheet._sbFull
                            onEditingFinished: {
                                settingsSheet._sbFormTouched = true
                                var v = settingsSheet.sponsorParseTime(text)
                                if (!isNaN(v)) text = pageRoot.formatDuration(Math.floor(v))
                                if (settingsSheet._sbPoi) sponsorEndField.text = text
                            }
                        }

                        FluTextButton {
                            text: "取当前"
                            font: FluTextStyle.Caption
                            disabled: settingsSheet._sbFull
                            onClicked: {
                                settingsSheet._sbFormTouched = true
                                sponsorStartField.text =
                                    pageRoot.formatDuration(Math.floor(mpvPlayer.position / 1000))
                                if (settingsSheet._sbPoi) sponsorEndField.text = sponsorStartField.text
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        FluText {
                            text: "结束"
                            font: FluTextStyle.Body
                            color: FluTheme.fontPrimaryColor
                            Layout.fillWidth: true
                        }

                        FluTextBox {
                            id: sponsorEndField
                            Layout.preferredWidth: 88
                            placeholderText: "未填"
                            disabled: settingsSheet._sbFull || settingsSheet._sbPoi
                            onEditingFinished: {
                                settingsSheet._sbFormTouched = true
                                var v = settingsSheet.sponsorParseTime(text)
                                if (!isNaN(v))
                                    text = pageRoot.formatDuration(Math.floor(v))
                            }
                        }

                        FluTextButton {
                            text: "取当前"
                            font: FluTextStyle.Caption
                            disabled: settingsSheet._sbFull || settingsSheet._sbPoi
                            onClicked: {
                                settingsSheet._sbFormTouched = true
                                sponsorEndField.text =
                                    pageRoot.formatDuration(Math.floor(mpvPlayer.position / 1000))
                            }
                        }
                    }

                    // 特殊分类的时间语义说明（full / poi 时时间框会自动禁用）
                    FluText {
                        Layout.fillWidth: true
                        visible: settingsSheet._sbFull || settingsSheet._sbPoi
                        text: settingsSheet._sbFull
                              ? "该分类标注整段视频，时间不用填。"
                              : "该分类只标注一个时间点，填开始时间即可。"
                        font: FluTextStyle.Caption
                        color: FluTheme.fontSecondaryColor
                        wrapMode: Text.Wrap
                    }

                    FluText {
                        Layout.fillWidth: true
                        visible: settingsSheet._sbError !== ""
                        text: settingsSheet._sbError
                        font: FluTextStyle.Caption
                        color: "#e53935"
                        wrapMode: Text.Wrap
                    }

                    FluText {
                        Layout.fillWidth: true
                        visible: settingsSheet._sbHint !== ""
                        text: settingsSheet._sbHint
                        font: FluTextStyle.Caption
                        color: "#e08a00"
                        wrapMode: Text.Wrap
                    }

                    FluButton {
                        Layout.fillWidth: true
                        text: settingsSheet._sbBusy || SponsorBlockManager.submitting
                              ? "提交中…"
                              : settingsSheet._sbCooldown > 0
                                ? ("请稍候 " + settingsSheet._sbCooldown + "s")
                                : "提交片段"
                        disabled: settingsSheet._sbBusy || SponsorBlockManager.submitting
                                  || settingsSheet._sbCooldown > 0
                        onClicked: settingsSheet.submitSponsorSegment()
                    }
                }

                // 排行昵称：社区服务器排行榜/统计里显示的名字（不设置就是公开 ID）
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: SponsorBlockManager.available

                    FluText {
                        text: "排行昵称"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }

                    FluTextBox {
                        id: sponsorNameField
                        Layout.preferredWidth: 120
                        placeholderText: "未设置"
                        maximumLength: 32
                        onAccepted: pageRoot.saveSponsorName()
                    }

                    FluTextButton {
                        text: "保存"
                        font: FluTextStyle.Caption
                        onClicked: pageRoot.saveSponsorName()
                    }
                }

                // 空降助手组的下边界（不可用时不需要，否则会和上一条线连成双线）
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    visible: SponsorBlockManager.available
                    color: FluTheme.dividerColor
                }

                // 常驻 mini 进度条开关：控制栏隐藏后底部显示无滑块进度细条
                //（含章节刻度与空降色块）
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    FluText {
                        text: "常驻进度条"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }

                    FluToggleSwitch {
                        checked: pageRoot.miniProgressEnabled
                        clickListener: function() {
                            pageRoot.miniProgressEnabled = !pageRoot.miniProgressEnabled
                            savePlayerSettings()
                        }
                    }
                }

                // 视频源（CDN）。默认固定华为云。
                //
                // 为什么要让用户固定：长视频是单条 HTTP 连接流式读取整个 m4s，
                // 连接得活十几分钟，中途被 CDN 回收很常见。重连若轮换到
                // cn-sccd / bcache 这类自建节点，它返回的流不完整（FFmpeg 报
                // "partial file" 后直接 EOF），会被判定成"视频正常播完"、
                // 画面冻住 —— 比单纯断一下严重得多（2026-10-31 日志实证）。
                // 固定单 CDN 后重连始终回同一家，不会漂到坏节点。
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    FluText {
                        text: "视频源"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }

                    FluComboBox {
                        id: cdnVendorCombo
                        Layout.preferredWidth: 132
                        // 0=默认(不干预) 1=自动(按华为>腾讯>阿里挑) 2/3/4=固定厂商
                        model: ["默认（不干预）", "自动", "华为云", "腾讯云", "阿里云"]
                        // 函数不是属性，绑定不会自动更新，这里只取一次初值
                        Component.onCompleted: {
                            var v = PlayUrlManager.cdnMode()
                            if (v >= 0 && v < model.length) currentIndex = v
                        }
                        onActivated: function(index) {
                            PlayUrlManager.setCdnMode(index)
                            pageInfoBar.showInfo("已切换视频源，重新打开视频生效")
                        }
                    }
                }

                // 字幕轨选择。没有字幕时只剩"关闭字幕"一项并置灰：
                // 控件位置保持不变，避免抽屉内容随视频上下跳
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    FluText {
                        text: "字幕"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }

                    FluComboBox {
                        id: subtitleCombo
                        Layout.preferredWidth: 132
                        model: pageRoot.subtitleComboLabels()
                        enabled: pageRoot.subtitleTracks.length > 0
                        // 0 = 关闭字幕，n = subtitleTracks[n-1]
                        function syncIndex() {
                            var idx = pageRoot.currentSubtitleIndex + 1
                            if (idx < 0 || idx >= model.length) idx = 0
                            currentIndex = idx
                        }
                        Component.onCompleted: syncIndex()
                        onActivated: function(index) { pageRoot.selectSubtitle(index - 1) }
                    }
                }

                // 视频解码格式（换编码要重新取 playurl，逻辑在 switchCodec 里）
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    FluText {
                        text: "视频解码格式"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }

                    FluComboBox {
                        id: codecCombo
                        Layout.preferredWidth: 132
                        model: pageRoot.codecOptions.map(function(o) { return o.name })
                        function syncIndex() {
                            var opts = pageRoot.codecOptions
                            for (var i = 0; i < opts.length; ++i) {
                                if (opts[i].value === pageRoot.currentCodec) {
                                    currentIndex = i
                                    return
                                }
                            }
                            currentIndex = 0
                        }
                        Component.onCompleted: syncIndex()
                        onActivated: function(index) {
                            pageRoot.switchCodec(pageRoot.codecOptions[index].value)
                        }
                    }
                }

                // 选择音质（含杜比全景声 / Hi-Res 无损；与控制栏音符菜单双向同步，
                // 都以 playUrlReady 带回的 currentAudioId 为准）
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    // 没有 dash.audio（番剧 FLV 单流 / 该视频只有一条音轨）时整行隐藏，
                    // 别留一个空下拉
                    visible: pageRoot.audioQualityOptions.length > 0

                    FluText {
                        text: "选择音质"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }

                    FluComboBox {
                        id: audioQualityCombo
                        Layout.preferredWidth: 132
                        model: pageRoot.audioQualityOptions.map(function(o) { return o.label })
                        // 按**实际生效**的档位选中，而不是用户偏好：选了 132K 但
                        // 视频没有这档时会自动回落，这里要如实显示回落后的档位
                        function syncIndex() {
                            var opts = pageRoot.audioQualityOptions
                            for (var i = 0; i < opts.length; ++i) {
                                if (opts[i].id === pageRoot.currentAudioId) {
                                    currentIndex = i
                                    return
                                }
                            }
                            currentIndex = -1
                        }
                        Component.onCompleted: syncIndex()
                        onActivated: function(index) {
                            var opt = pageRoot.audioQualityOptions[index]
                            if (!opt) return
                            pageRoot.switchAudio(opt.id)
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: FluTheme.dividerColor
                }

                // ---------- 视频信息 ----------
                // 打开后播放器左下角叠加实时解码信息（分辨率/编码/码率等）
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    FluText {
                        text: "视频信息"
                        font: FluTextStyle.Body
                        color: FluTheme.fontPrimaryColor
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                    }

                    FluToggleSwitch {
                        checked: pageRoot.showVideoInfo
                        clickListener: function() {
                            // 面板里的数值靠 videoInfoTimer 异步读，开关打开时
                            // 先触发一次刷新，避免刚打开是空白
                            if (mpvPlayer.hasVideo) {
                                videoInfoTimer.restart()
                            }
                            pageRoot.showVideoInfo = !pageRoot.showVideoInfo
                        }
                    }
                }

                // 底部留白：最后一项贴着窗口下沿会显得很挤
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 8
                }
            }
        }
    }

    // 字幕轨是异步拉到的（换视频时还会先清空），抽屉里的「字幕」下拉要跟着
    // 重新对齐。不挂在 ComboBox 的 onModelChanged 上：不同 Qt 版本对 model 的
    // NOTIFY 支持不一致，直接听页面属性最稳
    Connections {
        target: pageRoot
        function onSubtitleTracksChanged() {
            if (settingsSheet) settingsSheet.syncCombos()
        }
    }
}
