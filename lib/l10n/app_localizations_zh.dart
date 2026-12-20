import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get aboutFlauncher => '关于 LTvLauncher';

  @override
  String get addCategory => '添加类别';

  @override
  String get addSection => '添加分区';

  @override
  String get alphabetical => '按字母顺序';

  @override
  String get appCardHighlightAnimation => '应用卡片高亮动画';

  @override
  String get appInfo => '应用信息';

  @override
  String get appKeyClick => '按键提示音';

  @override
  String get applications => '应用';

  @override
  String get autoHideAppBar => '自动隐藏状态栏';

  @override
  String get backButtonAction => '返回键行为';

  @override
  String get category => '类别';

  @override
  String get categories => '类别';

  @override
  String get columnCount => '列数';

  @override
  String get date => '日期';

  @override
  String get dateAndTimeFormat => '日期和时间格式';

  @override
  String get delete => '删除';

  @override
  String get dialogOptionBackButtonActionDoNothing => '无操作';

  @override
  String get dialogOptionBackButtonActionShowScreensaver => '显示屏保';

  @override
  String get dialogOptionBackButtonActionShowClock => '显示时钟';

  @override
  String get dialogTextNoFileExplorer => '请安装文件管理器以选择图片。';

  @override
  String disambiguateCategoryTitle(String title) {
    return '$title（类别）';
  }

  @override
  String get gradient => '渐变';

  @override
  String get favoriteApps => '收藏应用';

  @override
  String get grid => '网格';

  @override
  String get height => '高度';

  @override
  String get hide => '隐藏';

  @override
  String get hiddenApplications => '已隐藏应用';

  @override
  String get launcherSections => '分区';

  @override
  String get layout => '布局';

  @override
  String get loading => '加载中';

  @override
  String get manual => '手动';

  @override
  String get modifySection => '修改分区';

  @override
  String get mustNotBeEmpty => '不能为空';

  @override
  String get name => '名称';

  @override
  String get newSection => '新建分区';

  @override
  String get nonTvApplications => '非电视应用';

  @override
  String get open => '打开';

  @override
  String get picture => '图片';

  @override
  String removeFrom(String name) {
    return '从$name中移除';
  }

  @override
  String get renameCategory => '重命名类别';

  @override
  String get reorder => '重新排序';

  @override
  String get row => '行';

  @override
  String get rowHeight => '行高';

  @override
  String get save => '保存';

  @override
  String get spacer => '间隔';

  @override
  String get statusBar => '状态栏';

  @override
  String get settings => '设置';

  @override
  String get show => '显示';

  @override
  String get showCategoryTitles => '显示类别标题';

  @override
  String get showCategoryAppCount => '在类别中显示应用数量';

  @override
  String get themes => '主题';

  @override
  String get hideHighlightOutlineOnHomescreen => '在主屏幕隐藏高亮边框';

  @override
  String get appSelectorTransitionAnimation => '应用选择器转场动画';

  @override
  String get sort => '排序';

  @override
  String get systemSettings => '系统设置';

  @override
  String get textEmptyCategory => '此类别为空。';

  @override
  String get time => '时间';

  @override
  String get tvApplications => '电视应用';

  @override
  String get type => '类型';

  @override
  String get uninstall => '卸载';

  @override
  String get wallpaper => '壁纸';

  @override
  String get withEllipsisAddTo => '添加到…';

  @override
  String get timeBasedWallpaper => '按时间切换壁纸';

  @override
  String get pickDayWallpaper => '选择日间壁纸';

  @override
  String get pickNightWallpaper => '选择夜间壁纸';

  @override
  String get accessibility => '无障碍';

  @override
  String get defaultLauncherIsDefault => 'LTvLauncher 是默认桌面';

  @override
  String get defaultLauncherNotDefault => 'LTvLauncher 不是默认桌面';

  @override
  String get setAsDefaultLauncher => '设为默认桌面';

  @override
  String get defaultLauncherDescription => '设为默认桌面后，按 Home 键将始终返回 LTvLauncher。电视开机也会直接进入 LTvLauncher。';

  @override
  String get inputs => '输入源';

  @override
  String get inputSources => '输入源';

  @override
  String get backupAndRestore => '备份与恢复';

  @override
  String get exportBackup => '导出备份';

  @override
  String get importBackup => '导入备份';

  @override
  String exportSuccess(String path) {
    return '备份已成功导出到 $path';
  }

  @override
  String get importSuccess => '备份导入成功';

  @override
  String get importConfirm => '确定要导入备份吗？这将会覆盖你当前的设置和布局。';

  @override
  String get noBackupFiles => '未找到备份文件';

  @override
  String importError(String error) {
    return '导入备份失败：$error';
  }

  @override
  String exportError(String error) {
    return '导出备份失败：$error';
  }

  @override
  String get shareBackup => '共享备份';

  @override
  String get notificationBell => '通知铃铛';

  @override
  String get autoHideNotificationBell => '自动隐藏通知铃铛';

  @override
  String get continueWatching => '继续观看';

  @override
  String get showContinueWatchingOnHome => '在主页显示「继续观看」';

  @override
  String get permissionDeniedContinueWatching => '显示「继续观看」需要权限';

  @override
  String get interface => '界面';

  @override
  String get system => '系统';

  @override
  String get accentColor => '强调色';

  @override
  String get miscellaneous => '其他';

  @override
  String get screensaverSettings => '屏保设置';

  @override
  String get screensaverClockStyle => '屏保时钟样式';

  @override
  String get screensaverAnimation => '屏幕保护动画';

  @override
  String get screensaverAnimationBounce => 'DVD 弹跳';

  @override
  String get screensaverAnimationBounceSubtitle => '经典 DVD 图标边缘碰撞变色弹跳';

  @override
  String get screensaverAnimationFade => '极简淡入淡出';

  @override
  String get screensaverAnimationFadeSubtitle => '在不同位置平滑淡出与淡入';

  @override
  String get screensaverAnimationScatter => '字符散开';

  @override
  String get screensaverAnimationScatterSubtitle => '趣味跳跃字符';

  @override
  String get dataUsagePeriod => '数据使用周期';

  @override
  String get notificationAccess => '通知访问权限';

  @override
  String get granted => '已授予';

  @override
  String get permissionRequired => '需要权限';

  @override
  String get systemWidePopupAlert => '全局弹窗提醒';

  @override
  String get overlayPermissionRequired => '需要悬浮窗权限';

  @override
  String get enabled => '已启用';

  @override
  String get disabled => '已禁用';

  @override
  String get showAppNamesBelowIcons => '在图标下方显示应用名称';

  @override
  String get dataUsage => '数据使用';

  @override
  String get networkIndicator => '网络指示器';

  @override
  String get homeButtonFix => 'Home 键修复（Google TV）';

  @override
  String get startOnBoot => '开机时启动 (Google TV / Fire TV)';

  @override
  String get appLanguage => '语言';

  @override
  String get systemDefault => '跟随系统';

  @override
  String get english => '英语';

  @override
  String get spanish => '西班牙语';

  @override
  String get ukrainian => '乌克兰语';

  @override
  String get chinese => '中文';

  @override
  String get french => '法语';

  @override
  String get german => '德语';

  @override
  String get japanese => '日语';

  @override
  String get portuguese => '葡萄牙语';

  @override
  String get russian => '俄语';

  @override
  String get italian => '意大利语';

  @override
  String get hindi => '印地语';

  @override
  String get korean => '韩语';

  @override
  String get arabic => '阿拉伯语';

  @override
  String get turkish => '土耳其语';

  @override
  String get slovenian => '斯洛文尼亚语';

  @override
  String get hebrew => '希伯来语';

  @override
  String get hidePersistentNotifications => '隐藏常驻通知';

  @override
  String get blockedNotificationApps => '已屏蔽的应用';

  @override
  String get blockAppNotifications => '屏蔽通知';

  @override
  String get unblockAppNotifications => '取消屏蔽通知';

  @override
  String get noBlockedApps => '暂无已屏蔽的应用';

  @override
  String get persistentNotification => '常驻';

  @override
  String get unblockAll => '全部取消屏蔽';

  @override
  String get weather => '天气';

  @override
  String get showWeatherWarnings => '显示降雨及天气预警';

  @override
  String get temperatureUnit => '温度单位';

  @override
  String get celsius => '摄氏度 (°C)';

  @override
  String get fahrenheit => '华氏度 (°F)';

  @override
  String get breezyWeatherSetupHint => '安装 Breezy Weather 并在其设置中开启“本地数据共享”/“Gadgetbridge”以显示天气和降雨预警。';

  @override
  String get displayAndScreensaver => '显示与屏幕保护程序';

  @override
  String get notifications => '通知';

  @override
  String get continueWatchingDescription => '在主屏幕上显示支持的应用最近观看的电影和电视剧';

  @override
  String get requestPermission => '请求权限';

  @override
  String get dismiss => '关闭';

  @override
  String get openApp => '打开';

  @override
  String get noBlockedAppsDesc => '当前所有应用均允许显示通知';

  @override
  String get notificationsAllowed => '允许通知';

  @override
  String get notificationsBlocked => '已屏蔽通知';

  @override
  String get dpadDismissHint => '左键: 关闭 • 确定: 选项';

  @override
  String get dpadOptionsHint => '确定: 选项';

  @override
  String get autoAddNewApps => '将新安装的应用添加到启动器';

  @override
  String get whatsNew => '新功能';

  @override
  String get supportUs => '支持我们';

  @override
  String get gotIt => '知道了';

  @override
  String get chineseTraditional => '繁体中文';

  @override
  String get clockSize => '时钟大小';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant(): super('zh_Hant');

  @override
  String get aboutFlauncher => '關於 LTvLauncher';

  @override
  String get addCategory => '新增分類';

  @override
  String get addSection => '新增區段';

  @override
  String get alphabetical => '依字母順序';

  @override
  String get appCardHighlightAnimation => '應用程式卡片醒目提示動畫';

  @override
  String get appInfo => '應用程式資訊';

  @override
  String get appKeyClick => '按鍵音效';

  @override
  String get applications => '應用程式';

  @override
  String get autoHideAppBar => '自動隱藏狀態列';

  @override
  String get backButtonAction => '返回鍵動作';

  @override
  String get category => '分類';

  @override
  String get categories => '分類';

  @override
  String get columnCount => '欄數';

  @override
  String get date => '日期';

  @override
  String get dateAndTimeFormat => '日期與時間格式';

  @override
  String get delete => '刪除';

  @override
  String get dialogOptionBackButtonActionDoNothing => '不執行動作';

  @override
  String get dialogOptionBackButtonActionShowScreensaver => '顯示螢幕保護程式';

  @override
  String get dialogOptionBackButtonActionShowClock => '顯示時鐘';

  @override
  String get dialogTextNoFileExplorer => '請先安裝檔案管理員才能選擇圖片。';

  @override
  String disambiguateCategoryTitle(String title) {
    return '$title（分類）';
  }

  @override
  String get gradient => '漸層';

  @override
  String get favoriteApps => '我的最愛';

  @override
  String get grid => '網格';

  @override
  String get height => '高度';

  @override
  String get hide => '隱藏';

  @override
  String get hiddenApplications => '已隱藏的應用程式';

  @override
  String get launcherSections => '區段';

  @override
  String get layout => '版面配置';

  @override
  String get loading => '載入中';

  @override
  String get manual => '手動';

  @override
  String get modifySection => '修改區段';

  @override
  String get mustNotBeEmpty => '不可為空白';

  @override
  String get name => '名稱';

  @override
  String get newSection => '新區段';

  @override
  String get nonTvApplications => '非電視應用程式';

  @override
  String get open => '開啟';

  @override
  String get picture => '圖片';

  @override
  String removeFrom(String name) {
    return '從 $name 移除';
  }

  @override
  String get renameCategory => '重新命名分類';

  @override
  String get reorder => '重新排序';

  @override
  String get row => '列';

  @override
  String get rowHeight => '列高';

  @override
  String get save => '儲存';

  @override
  String get spacer => '間隔';

  @override
  String get statusBar => '狀態列';

  @override
  String get settings => '設定';

  @override
  String get show => '顯示';

  @override
  String get showCategoryTitles => '顯示分類標題';

  @override
  String get showCategoryAppCount => '顯示分類中的應用程式數量';

  @override
  String get themes => '佈景主題';

  @override
  String get hideHighlightOutlineOnHomescreen => '在主畫面隱藏選取外框';

  @override
  String get appSelectorTransitionAnimation => '應用程式選擇器轉場動畫';

  @override
  String get sort => '排序';

  @override
  String get systemSettings => '系統設定';

  @override
  String get textEmptyCategory => '此分類是空的。';

  @override
  String get time => '時間';

  @override
  String get tvApplications => '電視應用程式';

  @override
  String get type => '類型';

  @override
  String get uninstall => '解除安裝';

  @override
  String get wallpaper => '桌布';

  @override
  String get withEllipsisAddTo => '加入至…';

  @override
  String get timeBasedWallpaper => '依時間變換桌布';

  @override
  String get pickDayWallpaper => '選擇日間桌布';

  @override
  String get pickNightWallpaper => '選擇夜間桌布';

  @override
  String get accessibility => '無障礙';

  @override
  String get defaultLauncherIsDefault => 'LTvLauncher 已設為預設啟動器';

  @override
  String get defaultLauncherNotDefault => 'LTvLauncher 不是預設啟動器';

  @override
  String get setAsDefaultLauncher => '設為預設啟動器';

  @override
  String get defaultLauncherDescription => '設為預設啟動器後，按下主畫面鍵一律會回到 LTvLauncher，電視開機時也會直接進入 LTvLauncher。';

  @override
  String get inputs => '輸入';

  @override
  String get inputSources => '輸入來源';

  @override
  String get backupAndRestore => '備份與還原';

  @override
  String get exportBackup => '匯出備份';

  @override
  String get importBackup => '匯入備份';

  @override
  String exportSuccess(String path) {
    return '備份已成功匯出至 $path';
  }

  @override
  String get importSuccess => '備份已成功匯入';

  @override
  String get importConfirm => '確定要匯入備份嗎？這會覆蓋你目前的設定與版面配置。';

  @override
  String get noBackupFiles => '找不到備份檔案';

  @override
  String importError(String error) {
    return '匯入備份失敗：$error';
  }

  @override
  String exportError(String error) {
    return '匯出備份失敗：$error';
  }

  @override
  String get shareBackup => '分享備份';

  @override
  String get notificationBell => '通知鈴鐺';

  @override
  String get autoHideNotificationBell => '自動隱藏通知鈴鐺';

  @override
  String get continueWatching => '繼續觀看';

  @override
  String get showContinueWatchingOnHome => '在主畫面顯示「繼續觀看」';

  @override
  String get permissionDeniedContinueWatching => '需要權限才能顯示「繼續觀看」';

  @override
  String get interface => '介面';

  @override
  String get system => '系統';

  @override
  String get accentColor => '強調色';

  @override
  String get miscellaneous => '其他';

  @override
  String get screensaverSettings => '螢幕保護程式設定';

  @override
  String get screensaverClockStyle => '螢幕保護程式時鐘樣式';

  @override
  String get screensaverAnimation => '螢幕保護程式動畫';

  @override
  String get screensaverAnimationBounce => 'DVD 彈跳';

  @override
  String get screensaverAnimationBounceSubtitle => '經典的 DVD 標誌漂浮彈跳，撞到邊緣時變換顏色';

  @override
  String get screensaverAnimationFade => '簡約淡入淡出';

  @override
  String get screensaverAnimationFadeSubtitle => '在新位置平順地淡出再淡入';

  @override
  String get screensaverAnimationScatter => '字元飛散';

  @override
  String get screensaverAnimationScatterSubtitle => '活潑彈跳的字元';

  @override
  String get dataUsagePeriod => '流量統計週期';

  @override
  String get notificationAccess => '通知存取權';

  @override
  String get granted => '已授權';

  @override
  String get permissionRequired => '需要權限';

  @override
  String get systemWidePopupAlert => '系統層級彈出提示';

  @override
  String get overlayPermissionRequired => '需要懸浮視窗權限';

  @override
  String get enabled => '已啟用';

  @override
  String get disabled => '已停用';

  @override
  String get showAppNamesBelowIcons => '在圖示下方顯示應用程式名稱';

  @override
  String get dataUsage => '流量用量';

  @override
  String get networkIndicator => '網路指示器';

  @override
  String get homeButtonFix => '主畫面鍵修正（Google TV）';

  @override
  String get startOnBoot => '開機時啟動（Google TV / Fire TV）';

  @override
  String get appLanguage => '語言';

  @override
  String get systemDefault => '系統預設';

  @override
  String get english => '英文';

  @override
  String get spanish => '西班牙文';

  @override
  String get ukrainian => '烏克蘭文';

  @override
  String get chinese => '簡體中文';

  @override
  String get french => '法文';

  @override
  String get german => '德文';

  @override
  String get japanese => '日文';

  @override
  String get portuguese => '葡萄牙文';

  @override
  String get russian => '俄文';

  @override
  String get italian => '義大利文';

  @override
  String get hindi => '印地文';

  @override
  String get korean => '韓文';

  @override
  String get arabic => '阿拉伯文';

  @override
  String get turkish => '土耳其文';

  @override
  String get slovenian => '斯洛維尼亞文';

  @override
  String get hebrew => '希伯來文';

  @override
  String get hidePersistentNotifications => '隱藏常駐通知';

  @override
  String get blockedNotificationApps => '已封鎖的應用程式';

  @override
  String get blockAppNotifications => '封鎖通知';

  @override
  String get unblockAppNotifications => '解除封鎖通知';

  @override
  String get noBlockedApps => '沒有已封鎖的應用程式';

  @override
  String get persistentNotification => '常駐';

  @override
  String get unblockAll => '全部解除封鎖';

  @override
  String get weather => '天氣';

  @override
  String get showWeatherWarnings => '顯示天氣與降雨警示';

  @override
  String get temperatureUnit => '溫度單位';

  @override
  String get celsius => '攝氏（°C）';

  @override
  String get fahrenheit => '華氏（°F）';

  @override
  String get breezyWeatherSetupHint => '請安裝 Breezy Weather，並在其設定中啟用「本機資料分享」/「Gadgetbridge」，才能看到天氣與降雨警示。';

  @override
  String get displayAndScreensaver => '顯示與螢幕保護程式';

  @override
  String get notifications => '通知';

  @override
  String get continueWatchingDescription => '在主畫面顯示支援的應用程式最近觀看的電影和影集';

  @override
  String get requestPermission => '要求權限';

  @override
  String get dismiss => '關閉';

  @override
  String get openApp => '開啟';

  @override
  String get noBlockedAppsDesc => '目前所有應用程式都可以顯示通知';

  @override
  String get notificationsAllowed => '已允許通知';

  @override
  String get notificationsBlocked => '已封鎖通知';

  @override
  String get dpadDismissHint => '左鍵：關閉 • OK：選項';

  @override
  String get dpadOptionsHint => 'OK：選項';

  @override
  String get autoAddNewApps => '將新安裝的應用程式加入啟動器';

  @override
  String get whatsNew => '更新內容';

  @override
  String get supportUs => '支持我們';

  @override
  String get gotIt => '知道了';

  @override
  String get chineseTraditional => '繁體中文';

  @override
  String get clockSize => '時鐘大小';
}
