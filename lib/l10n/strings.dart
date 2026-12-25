import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/font_design.dart';
import '../providers/app_locale_provider.dart';
import 'app_locale.dart';

part 'strings_fr.dart';

/// 表示文言の対訳表。現状は主要なナビゲーション・設定画面のみ対応し、
/// 残りは日本語のハードコードのまま（実装内容.mdの未実装項目を参照）。
class Strings {
  const Strings._({
    required this.navTalk,
    required this.navProfile,
    required this.navSettings,
    required this.navAccount,
    required this.yokochoInfoCount,
    required this.yokochoInfoCategory,
    required this.yokochoInfoPublished,
    required this.yokochoInfoTags,
    required this.yokochoNoteUse,
    required this.yokochoNoImage,
    required this.navYokocho,
    required this.yokochoSearchHint,
    required this.yokochoFilterAll,
    required this.yokochoFilterOwned,
    required this.yokochoFilterFavourites,
    required this.yokochoFilterCart,
    required this.yokochoEmpty,
    required this.yokochoFree,
    required this.yokochoAcquire,
    required this.yokochoAcquired,
    required this.yokochoAcquireFailed,
    required this.yokochoOwnedBadge,
    required this.yokochoAddFavourite,
    required this.yokochoRemoveFavourite,
    required this.yokochoAddCart,
    required this.yokochoRemoveCart,
    required this.yokochoAcquireAllFree,
    required this.yokochoEnding,
    required this.yokochoSignInNeeded,
    required this.addMenuDmTitleTemplate,
    required this.addMenuDmSubtitle,
    required this.addMenuGroupTitleTemplate,
    required this.addMenuGroupSubtitle,
    required this.talksSearchHint,
    required this.talksSearchNoResults,
    required this.talksSearchSectionMessages,
    required this.talksSearchScreenTitle,
    required this.settingsFolderAccount,
    required this.settingsFolderApplication,
    required this.settingsFolderDesign,
    required this.settingsFolderLanguage,
    required this.settingsFolderNotifications,
    required this.settingsNotificationsEnableTitle,
    required this.settingsNotificationsEnableSubtitle,
    required this.settingsNotificationsPermissionDeniedError,
    required this.settingsNotificationsDeviceTitle,
    required this.settingsNotificationsDeviceSubtitle,
    required this.settingsFolderTalk,
    required this.settingsNavChipsTitle,
    required this.settingsNavChipsDescription,
    required this.settingsNavChipsAlignmentTitle,
    required this.settingsNavChipsAlignmentNarrowTitle,
    required this.settingsNavChipsAlignmentWideTitle,
    required this.settingsNavChipsAlignmentSyncNote,
    required this.settingsNavChipsAlignStart,
    required this.settingsNavChipsAlignCenter,
    required this.settingsNavChipsAlignEnd,
    required this.settingsNavChipsAlignTop,
    required this.settingsCategoryListVerticalTitle,
    required this.settingsCategoryListHorizontalTitle,
    required this.settingsCategoryListVerticalWideTitle,
    required this.settingsCategoryListVerticalTop,
    required this.settingsCategoryListVerticalCenter,
    required this.settingsCategoryListVerticalBottom,
    required this.settingsNavChipsAlignBottom,
    required this.settingsNavChipsOrderTitle,
    required this.settingsNavChipsAccountTitle,
    required this.settingsNavChipsAccountSubtitle,
    required this.settingsNavChipsYokochoTitle,
    required this.settingsNavChipsYokochoSubtitle,
    required this.settingsCallJoinCameraTitle,
    required this.settingsCallJoinCameraSubtitle,
    required this.settingsFolderSupport,
    required this.settingsAnnouncements,
    required this.settingsCommunity,
    required this.communityPromptBody,
    required this.communityPromptLater,
    required this.communityPromptJoin,
    required this.settingsAboutApp,
    required this.settingsAppVersion,
    required this.settingsTermsOfService,
    required this.settingsPrivacyPolicy,
    required this.settingsDisclaimer,
    required this.settingsOpenSourceLicenses,
    required this.settingsBlockedUsersTitle,
    required this.settingsBlockedUsersEmpty,
    required this.settingsBlockedUsersLoadFailed,
    required this.settingsBlockedUsersUnblock,
    required this.settingsBlockedUsersShowMoreTemplate,
    required this.settingsAccentColor,
    required this.settingsAccentColorGekigaHint,
    required this.settingsAppearanceGekigaLockedHint,
    required this.settingsAppearance,
    required this.settingsAppearanceLight,
    required this.settingsAppearanceDark,
    required this.settingsAppearanceSystem,
    required this.darkVariantStandard,
    required this.darkVariantSoft,
    required this.darkVariantBlack,
    required this.settingsColorCode,
    required this.settingsColorPresets,
    required this.settingsTextColorTitle,
    required this.settingsTextColorDescription,
    required this.settingsTextColorGekigaDescription,
    required this.settingsTextColorLightLabel,
    required this.settingsOnAccentColorLabel,
    required this.settingsOnAccentColorAuto,
    required this.settingsTextColorDarkLabel,
    required this.settingsCustomColorRegister,
    required this.settingsCustomColorLimitReachedTemplate,
    required this.settingsCustomColorDeleteConfirmTitle,
    required this.settingsCustomColorDeleteConfirmButton,
    required this.settingsLogout,
    required this.settingsDisplayLanguage,
    required this.settingsTimeFormat,
    required this.settingsTimeFormat24h,
    required this.settingsTimeFormat12h,
    required this.settingsSubUI,
    required this.settingsUIDescription,
    required this.settingsUiStyleFlatLabel,
    required this.settingsUiStyleGekigaLabel,
    required this.settingsUiStyleGlassLabel,
    required this.settingsUiStyleBlockLabel,
    required this.settingsUiStyleChalkLabel,
    required this.settingsUiStyleKinariLabel,
    required this.settingsUiStyleSlantLabel,
    required this.settingsDesignPin,
    required this.settingsDesignUnpin,
    required this.settingsThemePackFallbackTemplate,
    required this.settingsThemePackSuspendedNotice,
    required this.settingsThemePackUpdateAvailable,
    required this.settingsCustomAppearanceInvalid,
    required this.settingsBackgroundPresetBoard,
    required this.settingsChatLayoutTitle,
    required this.settingsChatLayoutSideBySide,
    required this.settingsChatLayoutSideBySideDescription,
    required this.settingsChatLayoutAllLeft,
    required this.settingsChatLayoutAllLeftDescription,
    required this.settingsSlideTransitionTitle,
    required this.settingsSlideTransitionSlideBlur,
    required this.settingsSlideTransitionSlide,
    required this.settingsSlideTransitionSuck,
    required this.settingsSlideTransitionPop,
    required this.settingsSlideTransitionDraw,
    required this.settingsSlideTransitionSweep,
    required this.settingsAnimationTitle,
    required this.settingsAnimationDescription,
    required this.settingsAnimationToggle,
    required this.chatAttachmentExpired,
    required this.settingsTalksListLayoutTitle,
    required this.settingsTalksListLayoutNote,
    required this.settingsTextSizeTitle,
    required this.settingsTextSizeSubtitle,
    required this.settingsTextSizeExtraSmall,
    required this.settingsTextSizeSmall,
    required this.settingsTextSizeMedium,
    required this.settingsTextSizeLarge,
    required this.settingsTextSizeExtraLarge,
    required this.settingsIconSplitAdjustNote,
    required this.settingsIconSplitAdjustTitle,
    required this.settingsIconSplitAdjustButton,
    required this.settingsBackgroundParticlesTitle,
    required this.settingsBackgroundParticlesSubtitle,
    required this.settingsSlidePickTitle,
    required this.settingsSlidePickSubtitle,
    required this.settingsTabSwitchTransitionTitle,
    required this.settingsTabSwitchTransitionSubtitle,
    required this.settingsWaterMotionTitle,
    required this.settingsMotionLiquid,
    required this.settingsMotionImpact,
    required this.settingsMotionFlicker,
    required this.settingsMotionNone,
    required this.settingsMotionRing,
    required this.settingsMotionDraw,
    required this.settingsMotionSlide,
    required this.settingsWaterMotionSubtitle,
    required this.settingsTalksListMirrorTitle,
    required this.settingsTalksListMirrorSubtitle,
    required this.settingsRoomListSwipeTitle,
    required this.settingsRoomListSwipeNote,
    required this.settingsRoomListSwipeOpenTitle,
    required this.settingsRoomListSwipeOpenDescription,
    required this.settingsRoomListSwipeTabTitle,
    required this.settingsRoomListSwipeTabDescription,
    required this.settingsTalksListLayoutStandard,
    required this.settingsTalksListLayoutStandardDescription,
    required this.settingsTalksListLayoutIconSplit,
    required this.settingsTalksListLayoutIconSplitDescription,
    required this.settingsFontDesign,
    required this.fontDesignHannariMinchoLabel,
    required this.fontDesignKagurazakaLabel,
    required this.fontDesignKiwiMaruLabel,
    required this.fontDesignShipporiMinchoLabel,
    required this.fontDesignNotoSansJpLabel,
    required this.fontDesignNotoSerifJpLabel,
    required this.fontDesignGenShinGothicLabel,
    required this.fontDesignGenJyuuGothicLabel,
    required this.fontDesignRoundedMPlusLabel,
    required this.fontDesignGochikakutto851Label,
    required this.fontDesignMakinas4FlatLabel,
    required this.fontDesignKurobaraCinderellaLabel,
    required this.fontDesignPigmo01Label,
    required this.fontDesignKeifontLabel,
    required this.fontDesignPopRumCuteLabel,
    required this.fontDesignZenKakuGothicNewLabel,
    required this.fontDesignZenOldMinchoLabel,
    required this.fontDesignZenMaruGothicLabel,
    required this.fontDesignKleeOneLabel,
    required this.fontDesignYomogiLabel,
    required this.fontDesignKaiseiDecolLabel,
    required this.fontDesignBizUdpMinchoLabel,
    required this.fontDesignBizUdGothicLabel,
    required this.fontDesignChikaraDzuyoku851Label,
    required this.fontDesignChikaraYowaku851Label,
    required this.fontDesignKiwamiExclusiveNotice,
    required this.kiwamiOnlyTitle,
    required this.kiwamiOnlyFontBody,
    required this.kiwamiOnlyReadReceiptsBody,
    required this.kiwamiOnlyClose,
    required this.kiwamiUnavailableOnStore,
    required this.kiwamiOnlyProfileLimitBody,
    required this.workshopMoreWithKiwami,
    required this.workshopMoveEarlier,
    required this.calendarGoogleNotSynced,
    required this.sharePreparing,
    required this.groupRoomNotificationsLabel,
    required this.groupRoomReadReceiptsLabel,
    required this.calendarGoogleSyncNow,
    required this.workshopMoveLater,
    required this.kiwamiPurchase,
    required this.kiwamiSectionTitle,
    required this.kiwamiManage,
    required this.kiwamiManageTitle,
    required this.kiwamiManageExplain,
    required this.kiwamiManageOpenButton,
    required this.kiwamiCancelButton,
    required this.kiwamiCancelConfirmTitle,
    required this.kiwamiCancelConfirmBody,
    required this.kiwamiCancelConfirmAction,
    required this.kiwamiCancelDone,
    required this.kiwamiCancelFailed,
    required this.kiwamiStatusChecking,
    required this.kiwamiStatusUnavailable,
    required this.kiwamiStatusNone,
    required this.kiwamiStatusGranted,
    required this.kiwamiStatusActive,
    required this.kiwamiStatusCancelScheduled,
    required this.kiwamiStatusPastDue,
    required this.kiwamiStatusEnded,
    required this.kiwamiManageFailed,
    required this.kiwamiManageUnavailable,
    required this.fontDesignShowMoreTemplate,
    required this.fontDesignSameAsSystemLabel,
    required this.profileFontDesignSectionTitle,
    required this.profileAddFontDesign,
    required this.profileFontDesignDialogTitle,
    required this.profileFontDesignDialogEditTitle,
    required this.settingsSubSound,
    required this.settingsSoundRingtoneTitle,
    required this.settingsSubCallDisplay,
    required this.settingsCallMiniTitle,
    required this.settingsCallMiniVideoLabel,
    required this.settingsCallMiniBarLabel,
    required this.settingsCallMiniNoneLabel,
    required this.settingsCallMiniNoneHint,
    required this.settingsCallPipTitle,
    required this.settingsCallPipVideoLabel,
    required this.settingsCallPipAlwaysLabel,
    required this.settingsCallPipNeverLabel,
    required this.settingsCallPipHint,
    required this.settingsRingtoneEnabledTitle,
    required this.settingsRingEnabledSubtitle,
    required this.settingsSoundNotificationTitle,
    required this.soundPresetRetroLabel,
    required this.soundPresetMarimbaLabel,
    required this.soundPresetClassicLabel,
    required this.soundPresetFutureLabel,
    required this.soundPresetChimeLabel,
    required this.soundPresetPopLabel,
    required this.soundPresetHappyLabel,
    required this.soundUploadOptionLabel,
    required this.soundUploadTooLargeError,
    required this.soundUploadUnsupportedFormatError,
    required this.settingsAccountInfoSection,
    required this.settingsRhingSeedLabel,
    required this.settingsRhingSeedChange,
    required this.rhingSeedChangeNotice,
    required this.rhingSeedChangeNewLabel,
    required this.rhingSeedChangeSubmit,
    required this.rhingSeedChangeSameError,
    required this.rhingSeedChangeTooSoonTemplate,
    required this.rhingSeedChangeFailedTemplate,
    required this.rhingSeedChangeDone,
    required this.settingsSecurity,
    required this.settingsTwoFactor,
    required this.twoFactorEnabledStatus,
    required this.twoFactorDisabledStatus,
    required this.twoFactorSetupDialogTitle,
    required this.twoFactorSetupDescription,
    required this.twoFactorSecretKeyLabel,
    required this.twoFactorCodeLabel,
    required this.twoFactorEnrollButton,
    required this.twoFactorInvalidCodeError,
    required this.twoFactorDisableConfirmTitle,
    required this.twoFactorDisableConfirmMessage,
    required this.twoFactorDisableConfirmButton,
    required this.twoFactorRequiresRecentLoginError,
    required this.twoFactorReauthenticateButton,
    required this.twoFactorChallengeTitle,
    required this.twoFactorChallengeDescription,
    required this.twoFactorChallengeConfirmButton,
    required this.qrLoginDialogTitle,
    required this.qrLoginDialogDescription,
    required this.qrLoginComputerDescription,
    required this.qrLoginExpiredMessage,
    required this.qrLoginRefreshButton,
    required this.qrLoginSignInError,
    required this.passkeyCreateAccountButton,
    required this.passkeyCreateAccountNote,
    required this.passkeyCreateWarningTitle,
    required this.passkeyCreateWarningBody,
    required this.passkeyCreateWarningCheckbox,
    required this.passkeyCreateWarningContinue,
    required this.passkeyManagementSingleCredentialNote,
    required this.passkeyCreateFailed,
    required this.passkeySignInButton,
    required this.passkeySignInDialogDescription,
    required this.passkeySignInDialogRhingSeedLabel,
    required this.passkeySignInDialogSubmitButton,
    required this.passkeySignInDialogError,
    required this.loginLockedMessage,
    required this.passkeySignInDialogErrorNotFound,
    required this.passkeySignInDialogErrorNoPasskey,
    required this.qrLoginScanConfirmTitle,
    required this.qrLoginScanConfirmMessage,
    required this.qrLoginScanConfirmButton,
    required this.qrLoginInvalidQrError,
    required this.qrLoginApproveError,
    required this.qrLoginScanInstructionMessage,
    required this.qrLoginScanInstructionButton,
    required this.qrLoginScanButton,
    required this.qrIssueDialogTitle,
    required this.qrIssueDialogDescription,
    required this.qrIssueExpiresHint,
    required this.qrIssueRequestTitle,
    required this.qrIssueRequestMessage,
    required this.qrIssueAllow,
    required this.qrIssueDeny,
    required this.qrIssueApproved,
    required this.qrIssueError,
    required this.qrScanLoginButton,
    required this.qrScanLoginInstructionMessage,
    required this.qrScanLoginWaitingTitle,
    required this.qrScanLoginWaitingMessage,
    required this.qrScanLoginDenied,
    required this.qrScanLoginRequestError,
    required this.settingsPasskey,
    required this.passkeyManagementListTitle,
    required this.passkeyManagementEmptyMessage,
    required this.passkeyManagementAddButton,
    required this.passkeyManagementDeleteConfirmTitle,
    required this.passkeyManagementDeleteConfirmMessage,
    required this.passkeyManagementDeleteConfirmButton,
    required this.passkeyManagementLastCredentialWarning,
    required this.passkeyManagementAddError,
    required this.passkeyManagementDeleteError,
    required this.passkeyManagementRenameError,
    required this.passkeyManagementNameDialogTitle,
    required this.passkeyManagementNameDialogHint,
    required this.passkeyManagementRenameTooltip,
    required this.settingsQrLogin,
    required this.settingsDeleteAccount,
    required this.settingsSendKeyTitle,
    required this.settingsSendKeyEnterToSend,
    required this.settingsSendKeyCtrlEnterToSend,
    required this.settingsSendKeySilentEnterToSend,
    required this.settingsSendKeySilentCtrlEnterToSend,
    required this.settingsAdvancedSectionTitle,
    required this.settingsGroupLook,
    required this.settingsGroupMotion,
    required this.settingsGroupOperation,
    required this.settingsGroupLanguageTime,
    required this.settingsStickerSendModeTitle,
    required this.settingsStickerSendModeLine,
    required this.settingsStickerSendModeLineSubtitle,
    required this.settingsStickerSendModeDiscord,
    required this.settingsStickerSendModeDiscordSubtitle,
    required this.settingsDraftSyncTitle,
    required this.settingsDraftSyncSubtitle,
    required this.downloadSavedToPhotos,
    required this.downloadSavedToFolder,
    required this.downloadFailed,
    required this.settingsSuccessBannerTitle,
    required this.settingsSuccessBannerSubtitle,
    required this.settingsChatNameLineTitle,
    required this.settingsChatNameLineSubtitle,
    required this.back,
    required this.friendSearchTitle,
    required this.friendSearchHint,
    required this.friendSearchLabel,
    required this.friendSearchButton,
    required this.friendSearchSearchButton,
    required this.friendSearchNotFound,
    required this.friendSearchSelf,
    required this.friendRequestSent,
    required this.friendRequestAlreadySent,
    required this.friendRequestAlreadyFriends,
    required this.friendRequestAccept,
    required this.friendRequestDecline,
    required this.userProfileCardSendRequest,
    required this.userProfileCardAcceptRequest,
    required this.userProfileCardRequestPending,
    required this.userProfileCardComposerHint,
    required this.userProfileCardComposerOptionalNote,
    required this.userProfileCardComposerLimitNote,
    required this.userProfileCardComposerLockedHint,
    required this.userProfileCardAcceptNotice,
    required this.friendRequestIncomingSubtitle,
    required this.friendRequestOutgoingSubtitle,
    required this.friendRequestRespondFailed,
    required this.friendRequestMessageLabel,
    required this.friendRequestRateLimited,
    required this.accountSuspendedAutoUntilTemplate,
    required this.conversationPin,
    required this.conversationUnpin,
    required this.conversationMute,
    required this.conversationUnmute,
    required this.conversationBlock,
    required this.conversationBlockHint,
    required this.conversationUnblock,
    required this.contactAliasAction,
    required this.contactAliasTitle,
    required this.contactAliasHint,
    required this.contactAliasDescription,
    required this.contactAliasClear,
    required this.contactAliasOriginalTemplate,
    required this.conversationSortRecent,
    required this.conversationSortKana,
    required this.conversationSortUnreadFirst,
    required this.conversationBlockedCannotSend,
    required this.talksListPreviewImage,
    required this.talksListPreviewMulti,
    required this.talksListPreviewVideo,
    required this.talksListPreviewFile,
    required this.conversationReadReceiptsDisable,
    required this.conversationReadReceiptsEnable,
    required this.conversationReadReceiptsDisableConfirmTitle,
    required this.conversationReadReceiptsDisableConfirmMessage,
    required this.conversationReadReceiptsDisableConfirmButton,
    required this.conversationReadReceiptsProposeDisable,
    required this.conversationReadReceiptsProposeEnable,
    required this.conversationReadReceiptsBannerWaitingOff,
    required this.conversationReadReceiptsBannerWaitingOn,
    required this.conversationReadReceiptsBannerProposedOff,
    required this.conversationReadReceiptsBannerProposedOn,
    required this.conversationReadReceiptsBannerAcceptButton,
    required this.conversationReadReceiptsBannerDeclineButton,
    required this.conversationReadReceiptsBannerCancelButton,
    required this.conversationProposeSeverance,
    required this.severanceProposeDialogTitle,
    required this.severanceProposeDialogMessage,
    required this.severanceProposeButton,
    required this.severanceAcceptDialogTitle,
    required this.severanceAcceptDialogMessage,
    required this.severanceAcceptButton,
    required this.severanceBannerWaitingForOther,
    required this.severanceBannerCancelButton,
    required this.severanceBannerProposedByOther,
    required this.severanceBannerDeclineButton,
    required this.severanceBannerDeclinedByOther,
    required this.severanceBannerDeclinedOkButton,
    required this.severanceBannerAcceptButton,
    required this.readReceiptPopupTitle,
    required this.reactionListPopupTitle,
    required this.chatSelectionModeTitle,
    required this.chatDeleteConfirmTitle,
    required this.chatDeleteConfirmMessage,
    required this.chatDeleteConfirmButton,
    required this.chatReplyAction,
    required this.chatEditAction,
    required this.chatUnsendAction,
    required this.chatReactAction,
    required this.chatCopyAction,
    required this.chatPartialCopyAction,
    required this.chatSelectAction,
    required this.chatPinAction,
    required this.reportAction,
    required this.reportUserAction,
    required this.reportGroupAction,
    required this.reportTitleMessage,
    required this.reportTitleUser,
    required this.reportTitleGroup,
    required this.reportIntro,
    required this.reportReasonLabel,
    required this.reportReasonHarassment,
    required this.reportReasonSpam,
    required this.reportReasonSexual,
    required this.reportReasonChildSafety,
    required this.reportReasonViolence,
    required this.reportReasonIllegal,
    required this.reportReasonImpersonation,
    required this.reportReasonOther,
    required this.reportNoteHint,
    required this.reportSubmit,
    required this.reportSentTitle,
    required this.reportSentBody,
    required this.reportAlreadySentBody,
    required this.reportFailed,
    required this.reportTooMany,
    required this.reportClose,
    required this.chatUnpinAction,
    required this.chatPinnedMessagesTooltip,
    required this.chatPinnedMessagesEmpty,
    required this.chatSummaryAction,
    required this.chatSummarySelectionModeTitle,
    required this.chatSummaryCardTitle,
    required this.chatSummaryLoading,
    required this.chatSummaryNoText,
    required this.chatSummaryTooLarge,
    required this.chatSummaryRateLimited,
    required this.chatSummaryTimeout,
    required this.chatSummaryFailed,
    required this.chatScreenshotAction,
    required this.chatScreenshotSelectionModeTitle,
    required this.chatScreenshotDialogTitle,
    required this.chatScreenshotBlurCheckboxLabel,
    required this.chatScreenshotConfirmButton,
    required this.chatScreenshotErrorMessage,
    required this.chatScreenshotSplitMessage,
    required this.chatScreenshotSavedMessage,
    required this.chatScreenshotSavedToGalleryMessage,
    required this.chatScreenshotOpenFolderAction,
    required this.chatScreenshotPhotoPermissionDeniedMessage,
    required this.chatEditedLabel,
    required this.chatInputHint,
    required this.announcementContactFormLabel,
    required this.chatReplyingToLabel,
    required this.workshopDeleteCardButton,
    required this.workshopDeleteCardTitle,
    required this.workshopDeleteCardBody,
    required this.workshopReorderTooltip,
    required this.workshopFocalDone,
    required this.workshopFocalReset,
    required this.workshopFocalBackgroundAdjust,
    required this.workshopFocalIconAdjust,
    required this.workshopFocalCancel,
    required this.workshopIconBackground,
    required this.workshopIconBackgroundTransparent,
    required this.workshopIconBackgroundCustom,
    required this.workshopLayoutLabel,
    required this.workshopLayoutBottomLeft,
    required this.workshopLayoutBottomCenter,
    required this.workshopLayoutTopLeft,
    required this.workshopLayoutTopRight,
    required this.workshopLayoutCenter,
    required this.workshopLayoutBottomRight,
    required this.workshopAlignLabel,
    required this.workshopAlignStart,
    required this.workshopAlignCenter,
    required this.workshopAlignEnd,
    required this.mentionSectionMembers,
    required this.mentionSectionRoles,
    required this.mentionEveryoneDescription,
    required this.chatEditingLabel,
    required this.chatUnsendConfirmTitle,
    required this.chatUnsendConfirmMessage,
    required this.chatUnsendConfirmButton,
    required this.chatAttachFile,
    required this.chatAttachImage,
    required this.chatAttachVideo,
    required this.chatAttachCapture,
    required this.chatAttachPoll,
    required this.chatNoStickersMessage,
    required this.stickerPackNotFoundMessage,
    required this.stickerSearchHint,
    required this.stickerRecentTab,
    required this.settingsStickersSection,
    required this.settingsManageOwnedStickers,
    required this.settingsYokochoChipHidden,
    required this.stickerNotOwnedMessage,
    required this.chatAttachmentTooLargeMessage,
    required this.chatAttachmentTooManyMessage,
    required this.chatPendingTrayLimitMessage,
    required this.chatPendingTrayRemoveTooltip,
    required this.chatPendingTraySelectedCount,
    required this.chatPendingTrayDeleteSelected,
    required this.chatPendingTrayClearSelection,
    required this.chatPendingTraySelectLabel,
    required this.chatAttachmentBlockedExtensionMessage,
    required this.chatAttachmentSendFailedMessage,
    required this.chatResendAction,
    required this.chatAttachmentUploadingLabel,
    required this.downloadConfirmTitle,
    required this.downloadConfirmMessage,
    required this.downloadConfirmButton,
    required this.pdfOpenFailed,
    required this.mediaForwardTooltip,
    required this.mediaShareTooltip,
    required this.forwardDialogTitle,
    required this.forwardSearchHint,
    required this.forwardPreviewTitle,
    required this.forwardChooseHint,
    required this.forwardConfirm,
    required this.forwardNoResults,
    required this.forwardRecent,
    required this.forwardBack,
    required this.forwardSending,
    required this.forwardDone,
    required this.forwardFailed,
    required this.pdfPageCount,
    required this.pdfDownloadAction,
    required this.cancel,
    required this.add,
    required this.save,
    required this.done,
    required this.delete,
    required this.showLess,
    required this.profileIconSection,
    required this.profileBackgroundSection,
    required this.profileNicknameHint,
    required this.profileAddNickname,
    required this.profileAddStatusMessage,
    required this.profileNicknameDialogTitle,
    required this.profileNicknameDialogEditTitle,
    required this.profileNicknameDialogHint,
    required this.profileStatusMessageDialogTitle,
    required this.profileStatusMessageDialogEditTitle,
    required this.profileStatusMessageDialogHint,
    required this.profileSnsLinkSectionTitle,
    required this.profileAddSnsLink,
    required this.profileSnsLinkDialogTitle,
    required this.profileSnsLinkDialogEditTitle,
    required this.profileSnsLinkDialogHint,
    required this.profileSnsLinkInvalidError,
    required this.workshopSnsLinkFieldLabel,
    required this.profileSaveError,
    required this.profileIconUploadError,
    required this.profileBackgroundUploadError,
    required this.workshopCardNameLabel,
    required this.workshopCardDialogTitleNew,
    required this.workshopCardDialogTitleEdit,
    required this.workshopFieldIcon,
    required this.workshopFieldBackground,
    required this.workshopChoiceNone,
    required this.workshopFontChoiceSystem,
    required this.workshopChoiceSelected,
    required this.workshopChoiceSelect,
    required this.workshopEmptyMaterialHint,
    required this.fieldRequiredError,
    required this.enmusubiInviteLinkTitle,
    required this.enmusubiInviteLinkDescription,
    required this.enmusubiCopyLink,
    required this.enmusubiQrTitle,
    required this.enmusubiQrDescription,
    required this.enmusubiScanButton,
    required this.enmusubiScanScreenTitle,
    required this.inviteScreenTitle,
    required this.inviteConfirmDescriptionTemplate,
    required this.inviteScreenSendButton,
    required this.inviteScreenGoHome,
    required this.inviteScreenInvalid,
    required this.groupMenuProfileCard,
    required this.groupMenuMemberList,
    required this.groupMenuCreateInvite,
    required this.groupMenuManageRoles,
    required this.groupMenuManagePermissions,
    required this.groupPermissionMatrixHint,
    required this.groupPermissionMatrixHintWide,
    required this.groupPermissionColumnOwner,
    required this.groupPermissionColumnEveryone,
    required this.groupMenuOpenSettings,
    required this.groupMenuLeave,
    required this.groupRoleListEmpty,
    required this.groupRoleCreateDialogTitle,
    required this.groupRoleEditDialogTitle,
    required this.groupRoleDialogNameLabel,
    required this.groupRoleColorInvalid,
    required this.groupRoleColorNone,
    required this.groupRolePermissionsLabel,
    required this.groupPermissionLabel,
    required this.groupMenuEmojis,
    required this.emojiManageTitle,
    required this.emojiSlotsUsed,
    required this.emojiAddButton,
    required this.emojiPickImageButton,
    required this.emojiNameLabel,
    required this.emojiSectionGroup,
    required this.emojiSectionStandard,
    required this.emojiSectionRecent,
    required this.emojiGroupNames,
    required this.emojiSearchHint,
    required this.emojiPickerEmpty,
    required this.emojiNameHelp,
    required this.emojiRenameTitle,
    required this.emojiDeleteConfirm,
    required this.emojiEmpty,
    required this.emojiErrorFull,
    required this.emojiErrorDuplicate,
    required this.emojiErrorNoPermission,
    required this.emojiErrorGeneric,
    required this.emojiSaveButton,
    required this.emojiCancelButton,
    required this.emojiDeleteButton,
    required this.emojiPickerTabLabel,
    required this.emojiCropTitle,
    required this.emojiCropHint,
    required this.emojiCropChangeImage,
    required this.emojiCropConfirm,
    required this.emojiErrorUnavailable,
    required this.emojiNameInvalid,
    required this.groupRoleEveryoneNote,
    required this.callVideoFailed,
    required this.callBgmTitle,
    required this.callBgmAdd,
    required this.callBgmEmpty,
    required this.callBgmOtherPlaying,
    required this.callBgmVolume,
    required this.callBgmStop,
    required this.callBgmRemove,
    required this.callBgmAddFailed,
    required this.callBgmSelectedCount,
    required this.callBgmSelectAll,
    required this.callBgmClearSelection,
    required this.callBgmDeleteSelected,
    required this.callBgmDisc,
    required this.callBgmTabAlbums,
    required this.callBgmTabArtists,
    required this.callBgmRewind10,
    required this.callBgmForward10,
    required this.callBgmVolumeDown,
    required this.callBgmVolumeUp,
    required this.callScreenShare,
    required this.callScreenShareStop,
    required this.callScreenDeliveryFailed,
    required this.callScreenShareAndroidAudioNote,
    required this.callScreenShareLinuxNote,
    required this.callScreenShareLinuxNoMonitor,
    required this.callScreenDeliveryRetry,
    required this.callScreenShareChange,
    required this.callScreenShareQuality,
    required this.callScreenShareFps,
    required this.callScreenShareResolution,
    required this.callScreenShareAudio,
    required this.callScreenShareKiwami,
    required this.callScreenShareKiwamiOnly,
    required this.callScreenShareNoAudio,
    required this.callScreenShareAudioHint,
    required this.callScreenShareAudioOnly,
    required this.callScreenShareMuteMic,
    required this.callScreenShareVolume,
    required this.callScreenShareHint,
    required this.callScreenShareYourScreen,
    required this.callScreenSharingNow,
    required this.callScreenPreviewLiveTooltip,
    required this.callScreenPreviewStillTooltip,
    required this.callMicUnavailableLabel,
    required this.callMicUnavailableBanner,
    required this.callMicBusyAtJoinBanner,
    required this.callVolume,
    required this.callScreenShareReceiving,
    required this.callScreenShareReceiveFailed,
    required this.settingsMicDenoiseTitle,
    required this.settingsMicDenoiseDescription,
    required this.callIncomingVoice,
    required this.callIncomingVideo,
    required this.callBgmTabFavorites,
    required this.callBgmFavoriteAdd,
    required this.callBgmFavoriteRemove,
    required this.callBgmFavoritesEmpty,
    required this.callBgmFavoriteSelected,
    required this.callBgmUnfavoriteSelected,
    required this.callBgmUnknownArtist,
    required this.callBgmArtistPhotoSet,
    required this.callBgmArtistPhotoChange,
    required this.callBgmArtistPhotoRemove,
    required this.callBgmAddFolder,
    required this.callBgmImporting,
    required this.callBgmNoAudioInFolder,
    required this.callBgmNothingPlaying,
    required this.callBgmTotalDuration,
    required this.callBgmPrevious,
    required this.callBgmNext,
    required this.callBgmPause,
    required this.callBgmResume,
    required this.callBgmAllTracks,
    required this.callBgmAlbumNameHint,
    required this.callBgmSearchHint,
    required this.callBgmSearchNoResults,
    required this.callBgmSearchClear,
    required this.callBgmRename,
    required this.callBgmDeleteAlbum,
    required this.callBgmNoAlbum,
    required this.callBgmPlayAll,
    required this.callBgmOrderInOrder,
    required this.callBgmOrderNextAlbum,
    required this.callBgmOrderShuffle,
    required this.callBgmOrderRepeatOne,
    required this.callBgmHeadphones,
    required this.callBgmTrackCount,
    required this.callBgmResumeLast,
    required this.callBgmBack,
    required this.callBgmAlbumEmpty,
    required this.callBgmCreate,
    required this.callBgmTabPlaylists,
    required this.callBgmNewPlaylist,
    required this.callBgmPlaylistNameHint,
    required this.callBgmDeletePlaylist,
    required this.callBgmPlaylistEmpty,
    required this.callBgmPlaylistsNone,
    required this.callBgmAddToPlaylist,
    required this.callBgmRemoveFromPlaylist,
    required this.callSoundboardAdd,
    required this.callSoundboardEmpty,
    required this.callSoundboardAddFailed,
    required this.callSoundboardTooLarge,
    required this.callSoundboardFull,
    required this.callSoundboardMine,
    required this.callSoundboardShared,
    required this.callSoundboardVolume,
    required this.callSoundboardSearchHint,
    required this.callSoundboardUploadTitle,
    required this.callSoundboardEditTitle,
    required this.callSoundboardFile,
    required this.callSoundboardChooseFile,
    required this.callSoundboardBrowse,
    required this.callSoundboardName,
    required this.callSoundboardNameHint,
    required this.callSoundboardCancel,
    required this.callSoundboardUpload,
    required this.callSoundboardSave,
    required this.callSoundboardNoResults,
    required this.groupRoleDeleteConfirmTitle,
    required this.groupRoleDeleteConfirmButton,
    required this.groupRoleNoneLabel,
    required this.groupRolePickerTitle,
    required this.groupRoleMembersLabel,
    required this.groupRoleAssignAllLabel,
    required this.groupRoleJoinLabel,
    required this.groupRolePriorityTitle,
    required this.groupRolePriorityHint,
    required this.groupRoomRolePriorityMenuItem,
    required this.groupRoomRolePriorityResetButton,
    required this.groupRoomPostOverrideMenuItem,
    required this.groupRoomPostOverrideTitle,
    required this.groupRoomPostOverrideHint,
    required this.groupRoomPostOverrideInherit,
    required this.groupRoomPostOverrideAllow,
    required this.groupRoomPostOverrideDeny,
    required this.groupRoomPostDenied,
    required this.groupMenuEnableMultipleRooms,
    required this.dmMenuEnableMultipleRooms,
    required this.groupSettingsDefaultMuteLabel,
    required this.groupSettingsDefaultMuteHint,
    required this.groupSettingsDefaultReadReceiptsLabel,
    required this.groupSettingsDefaultReadReceiptsHint,
    required this.readReceiptsCountOnlyLabel,
    required this.readReceiptsCountOnlyHint,
    required this.groupRoomReadReceiptsCountOnly,
    required this.groupRoomReadReceiptsShowNames,
    required this.groupSettingsHistoryVisibleLabel,
    required this.groupSettingsHistoryVisibleHint,
    required this.groupRoomHistoryVisibleShow,
    required this.groupRoomHistoryVisibleHide,
    required this.webhookMenuLabel,
    required this.webhookTitle,
    required this.webhookDescription,
    required this.webhookEmpty,
    required this.webhookCreateButton,
    required this.webhookNameLabel,
    required this.webhookRoomLabel,
    required this.webhookCreateConfirm,
    required this.webhookCreatedTitle,
    required this.webhookUrlOnceWarning,
    required this.webhookCopyUrl,
    required this.webhookCopied,
    required this.webhookCurlLabel,
    required this.webhookDeleteTitle,
    required this.webhookDeleteBody,
    required this.webhookDeleteConfirm,
    required this.webhookLastUsed,
    required this.webhookNeverUsed,
    required this.webhookCreateFailed,
    required this.botCreate,
    required this.botNameLabel,
    required this.botCreatedTitle,
    required this.botTokenOnceWarning,
    required this.botCopyToken,
    required this.botCopied,
    required this.botRotate,
    required this.botDelete,
    required this.botDeleteTitle,
    required this.botDeleteBody,
    required this.botFailed,
    required this.botUsageTitle,
    required this.botUsageStep1,
    required this.botUsageStep2,
    required this.botUsageStep3,
    required this.botUsageAdvanced,
    required this.botUsageMore,
    required this.botApiLabel,
    required this.chatBotAddedNotice,
    required this.chatBotRemovedNotice,
    required this.assistantTitle,
    required this.assistantDescription,
    required this.aiBadgeLabel,
    required this.assistantCreate,
    required this.groupRoomCustomSettingsLabel,
    required this.groupRoomCustomSettingsHint,
    required this.dmMenuOpenSettings,
    required this.dmSettingsTooltip,
    required this.roomModeToggleLockedHint,
    required this.profileCardPickerLabel,
    required this.profileCardPickerStandardOption,
    required this.profileCardPickerStandardOptionWithName,
    required this.settingsProfileCardAssignmentTitle,
    required this.settingsProfileCardAssignmentHint,
    required this.settingsProfileCardAssignmentEmpty,
    required this.conversationProfileCardMenuLabel,
    required this.dmPartnerProfileCardMenuLabel,
    required this.workshopConversationCardAddDialogTitle,
    required this.workshopConversationCardAddEmpty,
    required this.workshopConversationCardSearchHint,
    required this.groupSettingsTooltip,
    required this.groupTransferOwnershipMenuItem,
    required this.groupTransferOwnershipConfirmTitle,
    required this.groupTransferOwnershipConfirmMessage,
    required this.groupTransferOwnershipConfirmButton,
    required this.groupProfileCardNameLabel,
    required this.groupProfileCardDescriptionLabel,
    required this.groupMemberListTitle,
    required this.groupMemberListPendingSection,
    required this.joinRequestBannerLabel,
    required this.groupMemberListMembersSection,
    required this.groupInviteDialogTitle,
    required this.groupInviteDialogDescription,
    required this.groupLeaveConfirmTitle,
    required this.groupLeaveConfirmMessage,
    required this.groupLeaveButton,
    required this.groupLeaveOwnerError,
    required this.groupDeleteMenuLabel,
    required this.groupDeleteConfirmTitle,
    required this.groupDeleteConfirmMessage,
    required this.groupDeleteButton,
    required this.groupJoinScreenTitle,
    required this.groupJoinInvalid,
    required this.groupJoinAlreadyMember,
    required this.groupJoinPending,
    required this.groupJoinDeclined,
    required this.groupJoinDeclinedSubtitle,
    required this.groupJoinDismissButton,
    required this.groupJoinDescriptionTemplate,
    required this.groupJoinNoApprovalDescriptionTemplate,
    required this.groupJoinRequestButton,
    required this.groupJoinNowButton,
    required this.groupSettingsRequiresApprovalLabel,
    required this.groupSettingsRequiresApprovalHint,
    required this.groupJoinRequestSent,
    required this.groupJoinOpenGroup,
    required this.groupJoinRetry,
    required this.settingsDeleteAccountConfirmTitle,
    required this.settingsDeleteAccountGraceOption,
    required this.settingsDeleteAccountGraceOptionSubtitle,
    required this.settingsDeleteAccountImmediate,
    required this.settingsDeleteAccountImmediateOptionSubtitle,
    required this.settingsDeleteAccountCancelButton,
    required this.accountDeleteOwnerGuardTitle,
    required this.accountDeleteOwnerGuardMessage,
    required this.accountDeleteOwnerGuardCleared,
    required this.accountDeleteOwnerGuardContinue,
    required this.accountRestoreTitle,
    required this.accountRestoreMessage,
    required this.accountRestoreButton,
    required this.accountRestoreSignOutButton,
    required this.accountSuspendedTitle,
    required this.accountSuspendedMessage,
    required this.accountSuspendedSignOutButton,
    required this.authLoadErrorTitle,
    required this.authLoadErrorMessage,
    required this.authLoadErrorRetryButton,
    required this.authLoadErrorSignOutButton,
    required this.chatAccountDeletedNotice,
    required this.chatAccountDeletedDeleteConversationPrompt,
    required this.chatAccountDeletedYesButton,
    required this.chatAccountDeletedNoButton,
    required this.chatAccountDeletedConfirmTitle,
    required this.chatAccountDeletedConfirmButton,
    required this.chatNoMoreHistory,
    required this.roomListAddDialogTitle,
    required this.roomListAddButton,
    required this.roomListDeleteConfirmTitle,
    required this.roomListDeleteConfirmButton,
    required this.roomRenameLabel,
    required this.roomMenuDeleteLabel,
    required this.roomDeleteLastRoomError,
    required this.roomFeatureDisableLabel,
    required this.roomFeatureEnableLabel,
    required this.dmMenuDeleteConversation,
    required this.chatAddToAlbumAction,
    required this.albumButtonTooltip,
    required this.albumListTitle,
    required this.albumListEmptyMessage,
    required this.albumCreateButtonLabel,
    required this.albumCreateDialogTitle,
    required this.albumNameFieldHint,
    required this.albumDeleteAction,
    required this.albumDeleteConfirmTitle,
    required this.albumDeleteConfirmMessage,
    required this.albumItemCountLabel,
    required this.albumRemoveItemAction,
    required this.albumRemoveItemConfirmTitle,
    required this.albumRemoveItemConfirmMessage,
    required this.albumPickerTitle,
    required this.albumPickerCreateNewOption,
    required this.albumAddedSnackbarMessage,
    required this.albumAddFailedSnackbarMessage,
    required this.albumAddSourceDeviceLabel,
    required this.albumAddSourceMessageLabel,
    required this.albumMessagePickerTitle,
    required this.albumMessagePickerEmptyMessage,
    required this.commonCreate,
    required this.calendarFullScreenTitle,
    required this.calendarPopupEmptyMessage,
    required this.calendarOpenMonthTooltip,
    required this.calendarTodayButton,
    required this.calendarCreateDialogTitle,
    required this.calendarEditDialogTitle,
    required this.calendarTitleFieldHint,
    required this.calendarDescriptionFieldHint,
    required this.calendarLocationFieldHint,
    required this.calendarAllDayLabel,
    required this.calendarStartLabel,
    required this.calendarEndLabel,
    required this.calendarDeleteAction,
    required this.calendarDeleteConfirmTitle,
    required this.calendarDeleteConfirmMessage,
    required this.calendarRsvpSectionTitle,
    required this.calendarRsvpStatusAttending,
    required this.calendarRsvpStatusNotAttending,
    required this.calendarRsvpStatusLate,
    required this.calendarRsvpStatusUndecided,
    required this.calendarRsvpStatusNoResponse,
    required this.calendarRsvpNoteFieldHint,
    required this.calendarRsvpMySectionTitle,
    required this.calendarRsvpSaveButton,
    required this.calendarEventCreatedMessageLabel,
    required this.calendarEventCreatedMessageConfirmAction,
    required this.noticeTargetDeletedLabel,
    required this.calendarTaskBannerLabel,
    required this.calendarRsvpEnabledLabel,
    required this.calendarRsvpPerDayLabel,
    required this.calendarRsvpDeadlineLabel,
    required this.calendarRsvpDeadlineNoneLabel,
    required this.calendarRsvpDeadlinePassedLabel,
    required this.calendarRsvpDeadlinePassedNotice,
    required this.calendarSyncStatusPendingLabel,
    required this.calendarSyncStatusSyncedLabel,
    required this.calendarSyncStatusFailedLabel,
    required this.calendarSyncStatusSkippedLabel,
    required this.calendarSyncOptInDialogTitle,
    required this.calendarSyncOptInDialogMessage,
    required this.calendarSyncOptInAcceptButton,
    required this.calendarSyncOptInDeclineButton,
    required this.settingsGoogleCalendarSyncSectionTitle,
    required this.settingsGoogleCalendarSyncLabel,
    required this.settingsGoogleCalendarSyncDisconnectAction,
    required this.settingsGoogleCalendarSyncDisconnectConfirmTitle,
    required this.settingsGoogleCalendarSyncDisconnectConfirmMessage,
    required this.calendarSyncSetupIncompleteError,
    required this.calendarSearchTooltip,
    required this.calendarSearchHint,
    required this.calendarSearchEmptyLabel,
    required this.calendarMoreEventsLabel,
    required this.calendarCategorySettingsTooltip,
    required this.calendarCategoryListTitle,
    required this.calendarWeekStartLabel,
    required this.calendarEndBeforeStartError,
    required this.calendarWeekStartSunday,
    required this.calendarWeekStartMonday,
    required this.calendarSystemLabel,
    required this.calendarSystemFollowGlobal,
    required this.calendarSystemGregorian,
    required this.calendarSystemJapanese,
    required this.calendarSystemNote,
    required this.holidayKindPublic,
    required this.holidayKindObservance,
    required this.holidayKindReligious,
    required this.holidaySettingsTitle,
    required this.holidayRegionJapan,
    required this.holidayObservancesLabel,
    required this.holidayReligionChristian,
    required this.holidayReligionBuddhist,
    required this.calendarSettingsFolderTitle,
    required this.calendarSettingsDefaultNote,
    required this.calendarSettingsThisChatTitle,
    required this.calendarCategoryListEmpty,
    required this.calendarCategoryCreateDialogTitle,
    required this.calendarCategoryEditDialogTitle,
    required this.calendarCategoryDialogNameLabel,
    required this.calendarCategoryColorInvalid,
    required this.calendarCategoryDeleteConfirmTitle,
    required this.calendarCategoryDeleteConfirmButton,
    required this.calendarCategoryNoneLabel,
    required this.calendarCategoryPickerLabel,
    required this.calendarAddChoiceDialogTitle,
    required this.calendarAddChoiceEventOption,
    required this.calendarAddChoiceEventSubtitle,
    required this.calendarAddChoiceCoordinationOption,
    required this.calendarAddChoiceCoordinationSubtitle,
    required this.scheduleCoordinationCreateDialogTitle,
    required this.scheduleCoordinationAddCandidateButton,
    required this.scheduleCoordinationCandidatePickerTitle,
    required this.scheduleCoordinationCandidateCountLabel,
    required this.scheduleCoordinationVoteYes,
    required this.scheduleCoordinationVoteMaybe,
    required this.scheduleCoordinationVoteNo,
    required this.scheduleCoordinationCandidatesSectionTitle,
    required this.scheduleCoordinationCreatedMessageLabel,
    required this.scheduleCoordinationCreatedMessageConfirmAction,
    required this.scheduleCoordinationTaskBannerLabel,
    required this.scheduleCoordinationFinalizeAction,
    required this.scheduleCoordinationFinalizeConfirmTitle,
    required this.scheduleCoordinationFinalizeConfirmMessage,
    required this.scheduleCoordinationFinalizedLabel,
    required this.scheduleCoordinationOpenEventAction,
    required this.scheduleCoordinationDeleteAction,
    required this.scheduleCoordinationDeleteConfirmTitle,
    required this.pollCreateDialogTitle,
    required this.pollQuestionFieldHint,
    required this.pollOptionFieldHint,
    required this.pollModeOptionsLabel,
    required this.pollModeMaruBatsuLabel,
    required this.pollAddOptionButton,
    required this.pollSetDeadlineCheckboxLabel,
    required this.pollAllowMultipleChoicesCheckboxLabel,
    required this.pollAnonymousCheckboxLabel,
    required this.pollAllowAddingOptionsCheckboxLabel,
    required this.pollMinimumOptionsError,
    required this.pollCreatedMessageLabel,
    required this.pollCreatedMessageConfirmAction,
    required this.pollTaskBannerLabel,
    required this.taskBannerHideConfirmTitle,
    required this.taskBannerHideConfirmMessage,
    required this.taskBannerHideAction,
    required this.pollVoteButton,
    required this.pollChangeVoteButton,
    required this.pollAnonymousNotice,
    required this.pollDeleteAction,
    required this.pollDeleteConfirmTitle,
    required this.pollListTitle,
    required this.pollListEmptyMessage,
    required this.pollResponseCountLabel,
    required this.pollClosedBadgeLabel,
    required this.pollSingleChoiceHint,
    required this.pollMultipleChoiceHint,
    required this.pollRemainingTimeLabel,
    required this.noteCreatedMessageLabel,
    required this.noteCreatedMessageOpenAction,
    required this.noteListTitle,
    required this.noteListEmptyMessage,
    required this.noteUntitledLabel,
    required this.noteTitleFieldHint,
    required this.noteTypeMarkdownLabel,
    required this.noteTypeJamLabel,
    required this.noteJamTextHint,
    required this.noteDrawClearConfirm,
    required this.noteDrawClearStrokesConfirm,
    required this.noteDrawClearConfirmButton,
    required this.noteDrawNothingToExport,
    required this.noteDrawColorHint,
    required this.noteDownloadFailed,
    required this.noteDownloadDefaultName,
    required this.noteDeleteAction,
    required this.noteDeleteConfirmTitle,
    required this.noteMenuHeading2,
    required this.noteMenuHeading3,
    required this.noteMenuBulletedList,
    required this.noteMenuNumberedList,
    required this.noteMenuQuote,
    required this.noteMenuAttachment,
    required this.noteMenuImage,
    required this.noteMenuVideo,
    required this.noteMenuAudio,
    required this.noteMenuFile,
    required this.noteMenuEmbed,
    required this.noteMenuTable,
    required this.noteMenuDivider,
    required this.noteMenuTableOfContents,
    required this.noteSelectionCut,
    required this.noteSelectionCopy,
    required this.noteSelectionPaste,
    required this.noteInsertTooltip,
    required this.noteMenuHeading1,
    required this.noteMenuBold,
    required this.noteMenuStrikethrough,
    required this.noteMenuCode,
    required this.noteMenuLink,
    required this.noteMenuUndo,
    required this.noteMenuRedo,
    required this.noteModeToReadLabel,
    required this.noteModeToEditLabel,
    required this.scheduledSendOptionSilent,
    required this.scheduledSendOptionSchedule,
    required this.scheduledPickerHelp,
    required this.scheduledChipLabel,
    required this.scheduledListMenuLabel,
    required this.scheduledListTitle,
    required this.scheduledListEmpty,
    required this.scheduledRescheduleAction,
    required this.scheduledCancelAction,
    required this.scheduledCancelConfirm,
    required this.scheduledFailedNotMember,
    required this.scheduledFailedMissing,
    required this.scheduledFailedInvalid,
    required this.scheduledLimitReached,
    required this.scheduledTimeTooSoon,
    required this.deadlineInPastError,
    required this.scheduledAdded,
    required this.scheduledAttachmentKind,
    required this.scheduledEditAction,
    required this.scheduledEditTitle,
    required this.scheduledEditHint,
    required this.scheduledEditEmpty,
    required this.scheduledEditFailed,
    required this.noteSelectedPrefix,
    required this.noteCharsUnit,
    required this.noteBlockMoveTooltip,
    required this.noteEmbedUrlPromptTitle,
    required this.noteEmbedUrlPromptHint,
    required this.noteEmbedUrlPromptConfirm,
    required this.noteTableOfContentsEmpty,
    required this.settingsPasscodeLockToggleLabel,
    required this.settingsPasscodeLockDescription,
    required this.settingsPasscodeBiometricToggleLabel,
    required this.settingsPasscodeChangeButton,
    required this.passcodeSetupTitle,
    required this.passcodeSetupEnterPrompt,
    required this.passcodeSetupConfirmPrompt,
    required this.passcodeSetupMismatchError,
    required this.passcodeSetupConfirmButton,
    required this.passcodeCurrentPrompt,
    required this.passcodeIncorrectError,
    required this.passcodeLockScreenTitle,
    required this.passcodeLockScreenBiometricButton,
    required this.passcodeLockScreenForgotButton,
    required this.passcodeLockoutMessageTemplate,
    required this.passcodeForgotDialogTitle,
    required this.passcodeForgotDialogMessage,
    required this.passcodeForgotDialogConfirmButton,
    required this.createGroupTitle,
    required this.createGroupNameLabel,
    required this.createGroupNameRequiredError,
    required this.createGroupMultiRoomTitle,
    required this.customEmojiInsertButton,
    required this.createGroupMultiRoomSubtitle,
    required this.createGroupNextButton,
    required this.createGroupMemberStepTitle,
    required this.createGroupSearchLabel,
    required this.createGroupNoFriends,
    required this.createGroupNoMatch,
    required this.createGroupFriendsLoadError,
    required this.createGroupSelectedCount,
    required this.genericErrorMessage,
    required this.genericErrorTemplate,
    required this.notFoundSubtitle,
    required this.notFoundBody,
    required this.notFoundBackToTop,
    required this.notFoundContact,
    required this.signInFailedTemplate,
    required this.signInTagline,
    required this.signInWithGoogleButton,
    required this.signInWithAppleButton,
    required this.authGateErrorTemplate,
    required this.rhingSeedSetupAppBarTitle,
    required this.rhingSeedSetupIntro,
    required this.rhingSeedSetupRules,
    required this.rhingSeedSetupInvalidError,
    required this.rhingSeedSetupTakenError,
    required this.rhingSeedSetupAlreadyRegisteredError,
    required this.rhingSeedSetupFailedTemplate,
    required this.rhingSeedSetupSubmitButton,
    required this.residenceSurveyAppBarTitle,
    required this.residenceSurveyIntro,
    required this.residenceSurveyPrivacyNote,
    required this.residenceSurveyLanguageLabel,
    required this.residenceSurveySearchHint,
    required this.residenceSurveyNoResults,
    required this.residenceSurveyPrefectureLabel,
    required this.residenceSurveyNotSelected,
    required this.residenceSurveyOutsideJapan,
    required this.residenceSurveySubmitButton,
    required this.residenceSurveySaveFailedTemplate,
    required this.settingsUsageGuide,
    required this.guideListIntro,
    required this.guideListDebugNotice,
    required this.settingsContact,
    required this.guideArticleOpen,
    required this.tutorialStop,
    required this.tutorialNext,
    required this.tutorialDoneTitle,
    required this.tutorialDoneClose,
    required this.tutorialStepCounterTemplate,
    required this.settingsResidence,
    required this.termsConsentAppBarTitle,
    required this.termsConsentIntro,
    required this.termsConsentTermsLink,
    required this.termsConsentPrivacyLink,
    required this.termsConsentDisclaimerLink,
    required this.termsConsentCheckbox,
    required this.termsConsentContinueButton,
    required this.accountSuspendedRemainingDaysTemplate,
    required this.accountSuspendedRemainingHoursTemplate,
    required this.chatJumpNotFoundMessage,
    required this.chatReturnToOriginalMessage,
    required this.chatNoMessagesYet,
    required this.callSummaryStartedAtTemplate,
    required this.callDurationHoursMinutesTemplate,
    required this.callDurationHoursTemplate,
    required this.callDurationMinutesSecondsTemplate,
    required this.callDurationMinutesTemplate,
    required this.callDurationSecondsTemplate,
    required this.callMissedLabel,
    required this.callCancelledLabel,
    required this.roomDefaultName,
    required this.talksEmptyDmTemplate,
    required this.talksEmptyGroupTemplate,
    required this.settingsHexColorFormatError,
    required this.cameraNotFoundError,
    required this.cameraStartFailedTemplate,
    required this.cameraSwitchFailedTemplate,
    required this.cameraRetakeButton,
    required this.cameraSendButton,
    required this.callStatusCalling,
    required this.callStatusConnecting,
    required this.callStatusActive,
    required this.callStatusEnded,
    required this.callCalleeBusy,
    required this.urgentCallConfirmTitle,
    required this.urgentCallConfirmBody,
    required this.urgentCallConfirmAction,
    required this.switchCallConfirmTitle,
    required this.switchCallConfirmBody,
    required this.switchCallConfirmAction,
    required this.settingsUrgentCallTitle,
    required this.settingsUrgentCallDescription,
    required this.settingsUrgentCallAllowed,
    required this.settingsUrgentCallNotAllowed,
    required this.settingsUrgentCallOpenSettings,
    required this.callConnectionUnstableEllipsis,
    required this.callConnectionUnstable,
    required this.callEstablishing,
    required this.callEstablishingSlow,
    required this.callEstablishingGroup,
    required this.callStatusEstablishing,
    required this.callPeerConnecting,
    required this.callFullMessageTemplate,
    required this.callDeclineButton,
    required this.callAnswerButton,
    required this.groupCallWaitingForOthers,
    required this.callReturnChip,
    required this.workshopStandardCardHint,
    required this.mediaSkipForwardLabel,
    required this.mediaSkipBackwardLabel,
    required this.mediaVideoUnplayableNotice,
    required this.groupCallInProgressBannerLabel,
    required this.callPresenceNamesTwo,
    required this.callPresenceNamesMore,
    required this.callPresenceChipLabel,
    required this.roomsLoadFailed,
    required this.roomsLoadRetry,
    required this.callPinWindow,
    required this.callUnpinWindow,
    required this.groupProfileCardChangeImage,
    required this.profileBirthdaySectionTitle,
    required this.profileAddBirthday,
    required this.birthdayYearLabel,
    required this.birthdayMonthLabel,
    required this.birthdayDayLabel,
    required this.birthdayYearUnset,
    required this.birthdayInvalidError,
    required this.workshopBirthdayFieldLabel,
    required this.workshopRhingSeedFieldLabel,
    required this.workshopRhingSeedFieldShortLabel,
    required this.settingsSeedSearchableTitle,
    required this.settingsSeedSearchableDescription,
    required this.switchAccountsSection,
    required this.switchAccountsAdd,
    required this.switchAccountsAddHint,
    required this.switchAccountsCurrent,
    required this.switchAccountsRemove,
    required this.switchAccountsRemoveTitle,
    required this.switchAccountsRemoveBody,
    required this.switchAccountsTrustTitle,
    required this.switchAccountsTrustBody,
    required this.switchAccountsTrustConfirm,
    required this.switchAccountsLimit,
    required this.switchAccountsKiwamiBody,
    required this.switchAccountsKiwamiLapsed,
    required this.switchAccountsReloginNeeded,
    required this.switchAccountsFailed,
    required this.switchAccountsAdded,
    required this.switchAccountsAddFailed,
    required this.switchAccountsAddingBanner,
    required this.switchAccountsSavedTitle,
    required this.switchAccountsCancelAdd,
    required this.switchAccountsLongPressHint,
    required this.switchAccountsLogoutTitle,
    required this.switchAccountsLogoutBody,
    required this.switchAccountsLogout,
    required this.switchAccountsSwitching,
    required this.switchAccountsCallNotEntered,
    required this.workshopBirthdayNotRegisteredHint,
    required this.workshopFontLabel,
    required this.workshopFontShortLabel,
    required this.workshopFontColorLabel,
    required this.workshopFontColorShortLabel,
  });

  final String navTalk;
  final String navProfile;
  final String navSettings;
  final String navAccount;
  final String yokochoInfoCount;
  final String yokochoInfoCategory;
  final String yokochoInfoPublished;
  final String yokochoInfoTags;
  final String yokochoNoteUse;
  final String yokochoNoImage;
  final String navYokocho;
  final String yokochoSearchHint;
  final String yokochoFilterAll;
  final String yokochoFilterOwned;
  final String yokochoFilterFavourites;
  final String yokochoFilterCart;
  final String yokochoEmpty;
  final String yokochoFree;
  final String yokochoAcquire;
  final String yokochoAcquired;
  final String yokochoAcquireFailed;
  final String yokochoOwnedBadge;
  final String yokochoAddFavourite;
  final String yokochoRemoveFavourite;
  final String yokochoAddCart;
  final String yokochoRemoveCart;
  final String yokochoAcquireAllFree;
  final String yokochoEnding;
  final String yokochoSignInNeeded;

  /// 一対/DM等の用語を差し込んだタイトルを組み立てる（例: 「一対を始める」）。
  final String Function(String dmTerm) addMenuDmTitleTemplate;
  final String addMenuDmSubtitle;

  /// 広場/Server等の用語を差し込んだタイトルを組み立てる（例: 「広場を作る」）。
  final String Function(String plazaTerm) addMenuGroupTitleTemplate;
  final String addMenuGroupSubtitle;
  final String talksSearchHint;
  final String talksSearchNoResults;

  /// 語らい検索結果のメッセージ内容一致セクションの見出し（2026-09-12追加）。
  /// 一対/広場の見出しは`Vocabulary.dm`/`Vocabulary.plaza`を再利用するため
  /// 専用フィールドは無い。
  final String talksSearchSectionMessages;

  /// モバイル実機＋アイコン＋寄合一覧レイアウト専用の検索フルページ
  /// （`TalksSearchScreen`）のAppBarタイトル（2026-09-12追加）。
  final String talksSearchScreenTitle;

  final String settingsFolderAccount;
  final String settingsFolderApplication;
  final String settingsFolderDesign;
  final String settingsFolderLanguage;
  final String settingsFolderNotifications;
  final String settingsNotificationsEnableTitle;
  final String settingsNotificationsEnableSubtitle;
  final String settingsNotificationsPermissionDeniedError;

  /// 「他のアカウントの通知も受け取る」トグル（2026-12-01、2026-11-27の
  /// 「このアカウントの通知を受け取る」から作り直した）。複数アカウントを保存した端末で、
  /// 使っていないアカウント宛ての通知を止める為。
  final String settingsNotificationsDeviceTitle;
  final String settingsNotificationsDeviceSubtitle;

  final String settingsFolderTalk;
  final String settingsNavChipsTitle;
  final String settingsNavChipsDescription;
  final String settingsNavChipsAlignmentTitle;
  final String settingsNavChipsAlignmentNarrowTitle;
  final String settingsNavChipsAlignmentWideTitle;
  final String settingsNavChipsAlignmentSyncNote;
  final String settingsNavChipsAlignStart;
  final String settingsNavChipsAlignCenter;
  final String settingsNavChipsAlignEnd;
  final String settingsNavChipsAlignTop;
  final String settingsCategoryListVerticalTitle;
  final String settingsCategoryListHorizontalTitle;
  final String settingsCategoryListVerticalWideTitle;
  final String settingsCategoryListVerticalTop;
  final String settingsCategoryListVerticalCenter;
  final String settingsCategoryListVerticalBottom;
  final String settingsNavChipsAlignBottom;
  final String settingsNavChipsOrderTitle;
  final String settingsNavChipsAccountTitle;
  final String settingsNavChipsAccountSubtitle;
  final String settingsNavChipsYokochoTitle;
  final String settingsNavChipsYokochoSubtitle;
  final String settingsCallJoinCameraTitle;
  final String settingsCallJoinCameraSubtitle;
  final String settingsFolderSupport;
  final String settingsAnnouncements;

  /// 設定>運営の「Rhingコミュニティに参加」（2026-11-07）。
  final String settingsCommunity;
  final String communityPromptBody;
  final String communityPromptLater;
  final String communityPromptJoin;
  final String settingsAboutApp;
  final String settingsAppVersion;
  final String settingsTermsOfService;
  final String settingsPrivacyPolicy;
  final String settingsDisclaimer;
  final String settingsOpenSourceLicenses;
  final String settingsBlockedUsersTitle;
  final String settingsBlockedUsersEmpty;
  final String settingsBlockedUsersLoadFailed;
  final String settingsBlockedUsersUnblock;

  /// ブロックしたユーザー一覧が[kBlockedUsersPreviewCount]件を超える場合に
  /// 表示する「もっと見る」バーの文言（残り件数を差し込む、2026-09-14追加）。
  final String Function(int remaining) settingsBlockedUsersShowMoreTemplate;
  final String settingsAccentColor;
  final String settingsAccentColorGekigaHint;
  final String settingsAppearanceGekigaLockedHint;
  final String settingsAppearance;
  final String settingsAppearanceLight;
  final String settingsAppearanceDark;
  final String settingsAppearanceSystem;
  final String darkVariantStandard;
  final String darkVariantSoft;
  final String darkVariantBlack;
  final String settingsColorCode;
  final String settingsColorPresets;
  final String settingsTextColorTitle;
  final String settingsTextColorDescription;
  final String settingsTextColorGekigaDescription;
  final String settingsTextColorLightLabel;

  /// アクセントで塗った面の上に乗る文字・アイコンの色（2026-11-06）。
  final String settingsOnAccentColorLabel;
  final String settingsOnAccentColorAuto;
  final String settingsTextColorDarkLabel;
  final String settingsCustomColorRegister;
  final String Function(int max) settingsCustomColorLimitReachedTemplate;
  final String settingsCustomColorDeleteConfirmTitle;
  final String settingsCustomColorDeleteConfirmButton;
  final String settingsLogout;
  final String settingsDisplayLanguage;
  final String settingsTimeFormat;
  final String settingsTimeFormat24h;
  final String settingsTimeFormat12h;
  final String settingsSubUI;
  final String settingsUIDescription;

  /// UIスタイル選択肢（2026-07-29追加、2026-08-12改名: シンプル→フラット）。
  /// 「フラット」は現行の標準見た目、「劇画」は手描き風・ギザギザした
  /// 太い黒線・モノクロの吹き出しのメッセージ画面用スタイル
  /// （現時点ではメッセージ画面のみ対応）。
  final String settingsUiStyleFlatLabel;
  final String settingsUiStyleGekigaLabel;
  final String settingsUiStyleGlassLabel;
  final String settingsUiStyleBlockLabel;
  final String settingsUiStyleChalkLabel;
  final String settingsUiStyleKinariLabel;
  final String settingsUiStyleSlantLabel;

  /// 設定>UIのデザイン一覧のピン留め（2026-11-26）。
  final String settingsDesignPin;
  final String settingsDesignUnpin;

  /// 選んだ意匠を読めず、標準の版画へ戻した時の1行。`reason`は読めなかった理由。
  final String Function(String reason) settingsThemePackFallbackTemplate;

  /// 取得した意匠の配信が停止され、標準の版画へ戻した時の1行。
  final String settingsThemePackSuspendedNotice;

  /// 取得した意匠に、新しい版が公開されている時の1行。
  final String settingsThemePackUpdateAvailable;
  final String settingsCustomAppearanceInvalid;
  final String settingsBackgroundPresetBoard;

  /// 「メッセージの表示」（2026-07-30改名、旧称: 語らいの表示）。旧「入力」
  /// カテゴリ廃止に伴い、語らいカテゴリへ移動した（settings_tab.dart参照）。
  final String settingsChatLayoutTitle;
  final String settingsChatLayoutSideBySide;
  final String settingsChatLayoutSideBySideDescription;
  final String settingsChatLayoutAllLeft;
  final String settingsChatLayoutAllLeftDescription;
  final String settingsSlideTransitionTitle;
  final String settingsSlideTransitionSlideBlur;
  final String settingsSlideTransitionSlide;
  final String settingsSlideTransitionSuck;
  final String settingsSlideTransitionPop;
  final String settingsSlideTransitionDraw;
  final String settingsSlideTransitionSweep;
  final String settingsAnimationTitle;
  final String settingsAnimationDescription;
  final String settingsAnimationToggle;

  /// 保存期限で添付が消えたメッセージの案内（2026-11-28）。
  final String chatAttachmentExpired;

  /// 縦表示での語らい一覧レイアウト（2026-09-11追加、設定＞語らい）。
  final String settingsTalksListLayoutTitle;
  final String settingsTalksListLayoutNote;
  final String settingsTextSizeTitle;
  final String settingsTextSizeSubtitle;
  final String settingsTextSizeExtraSmall;
  final String settingsTextSizeSmall;
  final String settingsTextSizeMedium;
  final String settingsTextSizeLarge;
  final String settingsTextSizeExtraLarge;
  final String settingsIconSplitAdjustNote;
  final String settingsIconSplitAdjustTitle;
  final String settingsIconSplitAdjustButton;
  final String settingsBackgroundParticlesTitle;
  final String settingsBackgroundParticlesSubtitle;
  final String settingsSlidePickTitle;
  final String settingsSlidePickSubtitle;
  final String settingsTabSwitchTransitionTitle;
  final String settingsTabSwitchTransitionSubtitle;
  final String settingsWaterMotionTitle;
  final String settingsMotionLiquid;
  final String settingsMotionImpact;
  final String settingsMotionFlicker;
  final String settingsMotionNone;
  final String settingsMotionRing;
  final String settingsMotionDraw;
  final String settingsMotionSlide;
  final String settingsWaterMotionSubtitle;
  final String settingsTalksListMirrorTitle;
  final String settingsTalksListMirrorSubtitle;
  final String settingsRoomListSwipeTitle;
  final String settingsRoomListSwipeNote;
  final String settingsRoomListSwipeOpenTitle;
  final String settingsRoomListSwipeOpenDescription;
  final String settingsRoomListSwipeTabTitle;
  final String settingsRoomListSwipeTabDescription;
  final String settingsTalksListLayoutStandard;
  final String settingsTalksListLayoutStandardDescription;
  final String settingsTalksListLayoutIconSplit;
  final String settingsTalksListLayoutIconSplitDescription;
  final String settingsFontDesign;
  final String fontDesignHannariMinchoLabel;
  final String fontDesignKagurazakaLabel;
  final String fontDesignKiwiMaruLabel;
  final String fontDesignShipporiMinchoLabel;
  final String fontDesignNotoSansJpLabel;
  final String fontDesignNotoSerifJpLabel;
  final String fontDesignGenShinGothicLabel;
  final String fontDesignGenJyuuGothicLabel;
  final String fontDesignRoundedMPlusLabel;
  final String fontDesignGochikakutto851Label;
  final String fontDesignMakinas4FlatLabel;
  final String fontDesignKurobaraCinderellaLabel;
  final String fontDesignPigmo01Label;
  final String fontDesignKeifontLabel;
  final String fontDesignPopRumCuteLabel;
  final String fontDesignZenKakuGothicNewLabel;
  final String fontDesignZenOldMinchoLabel;
  final String fontDesignZenMaruGothicLabel;
  final String fontDesignKleeOneLabel;
  final String fontDesignYomogiLabel;
  final String fontDesignKaiseiDecolLabel;
  final String fontDesignBizUdpMinchoLabel;
  final String fontDesignBizUdGothicLabel;
  final String fontDesignChikaraDzuyoku851Label;
  final String fontDesignChikaraYowaku851Label;
  final String fontDesignKiwamiExclusiveNotice;

  /// 極み限定の機能を、極みでない人が使おうとした時の案内（2026-10-17追加）。
  final String kiwamiOnlyTitle;
  final String kiwamiOnlyFontBody;
  final String kiwamiOnlyReadReceiptsBody;
  final String kiwamiOnlyClose;
  final String kiwamiUnavailableOnStore;
  final String kiwamiOnlyProfileLimitBody;
  final String workshopMoreWithKiwami;
  final String workshopMoveEarlier;
  final String calendarGoogleNotSynced;
  final String sharePreparing;
  final String groupRoomNotificationsLabel;
  final String groupRoomReadReceiptsLabel;
  final String calendarGoogleSyncNow;
  final String workshopMoveLater;
  final String kiwamiPurchase;
  final String kiwamiSectionTitle;
  final String kiwamiManage;

  /// 契約の管理の確認ポップアップ（2026-12-11）。決済サービスの管理画面へ移る前に出す。
  final String kiwamiManageTitle;
  final String kiwamiManageExplain;
  final String kiwamiManageOpenButton;

  /// 契約の管理のポップアップの、アプリ内の解約（2026-12-11）。
  final String kiwamiCancelButton;
  final String kiwamiCancelConfirmTitle;
  final String kiwamiCancelConfirmBody;
  final String kiwamiCancelConfirmAction;
  final String kiwamiCancelDone;
  final String kiwamiCancelFailed;

  /// 契約の管理のポップアップの、自分の契約状態の表示（2026-12-11）。日付は「年/月/日」。
  final String kiwamiStatusChecking;
  final String kiwamiStatusUnavailable;
  final String kiwamiStatusNone;
  final String kiwamiStatusGranted;
  final String Function(String date) kiwamiStatusActive;
  final String Function(String date) kiwamiStatusCancelScheduled;
  final String kiwamiStatusPastDue;
  final String kiwamiStatusEnded;
  final String kiwamiManageFailed;
  final String kiwamiManageUnavailable;
  final String Function(int remaining) fontDesignShowMoreTemplate;

  /// 蔵のフォントデザイン素材・工房のカード割り当てで選べる「システムと同じ」
  /// （見る側の端末のフォントデザイン設定を継承し、上書きしない）の選択肢ラベル。
  final String fontDesignSameAsSystemLabel;
  final String profileFontDesignSectionTitle;
  final String profileAddFontDesign;
  final String profileFontDesignDialogTitle;
  final String profileFontDesignDialogEditTitle;
  final String settingsSubSound;
  final String settingsSoundRingtoneTitle;
  final String settingsSubCallDisplay;
  final String settingsCallMiniTitle;
  final String settingsCallMiniVideoLabel;
  final String settingsCallMiniBarLabel;
  final String settingsCallMiniNoneLabel;
  final String settingsCallMiniNoneHint;
  final String settingsCallPipTitle;
  final String settingsCallPipVideoLabel;
  final String settingsCallPipAlwaysLabel;
  final String settingsCallPipNeverLabel;
  final String settingsCallPipHint;
  final String settingsRingtoneEnabledTitle;
  final String settingsRingEnabledSubtitle;
  final String settingsSoundNotificationTitle;
  final String soundPresetRetroLabel;
  final String soundPresetMarimbaLabel;
  final String soundPresetClassicLabel;
  final String soundPresetFutureLabel;
  final String soundPresetChimeLabel;
  final String soundPresetPopLabel;
  final String soundPresetHappyLabel;
  final String soundUploadOptionLabel;
  final String soundUploadTooLargeError;
  final String soundUploadUnsupportedFormatError;
  final String settingsAccountInfoSection;
  final String settingsRhingSeedLabel;
  final String settingsRhingSeedChange;
  final String rhingSeedChangeNotice;
  final String rhingSeedChangeNewLabel;
  final String rhingSeedChangeSubmit;
  final String rhingSeedChangeSameError;
  final String Function(String date) rhingSeedChangeTooSoonTemplate;
  final String Function(Object error) rhingSeedChangeFailedTemplate;
  final String rhingSeedChangeDone;
  final String settingsSecurity;
  final String settingsTwoFactor;
  final String twoFactorEnabledStatus;
  final String twoFactorDisabledStatus;
  final String twoFactorSetupDialogTitle;
  final String twoFactorSetupDescription;
  final String twoFactorSecretKeyLabel;
  final String twoFactorCodeLabel;
  final String twoFactorEnrollButton;
  final String twoFactorInvalidCodeError;
  final String twoFactorDisableConfirmTitle;
  final String twoFactorDisableConfirmMessage;
  final String twoFactorDisableConfirmButton;
  final String twoFactorRequiresRecentLoginError;
  final String twoFactorReauthenticateButton;
  final String twoFactorChallengeTitle;
  final String twoFactorChallengeDescription;
  final String twoFactorChallengeConfirmButton;
  final String qrLoginDialogTitle;
  final String qrLoginDialogDescription;

  /// コンピューターのログイン画面の、QRコードの説明（2026-12-01）。コンピューターは、QRコードを
  /// 読み取らず、表示するだけなので、読み取りの案内は入れない。
  final String qrLoginComputerDescription;
  final String qrLoginExpiredMessage;
  final String qrLoginRefreshButton;
  final String qrLoginSignInError;
  final String passkeyCreateAccountButton;
  final String passkeyCreateAccountNote;
  final String passkeyCreateWarningTitle;
  final String passkeyCreateWarningBody;
  final String passkeyCreateWarningCheckbox;
  final String passkeyCreateWarningContinue;
  final String passkeyManagementSingleCredentialNote;
  final String passkeyCreateFailed;
  final String passkeySignInButton;
  final String passkeySignInDialogDescription;
  final String passkeySignInDialogRhingSeedLabel;
  final String passkeySignInDialogSubmitButton;
  final String passkeySignInDialogError;
  final String Function(int minutes) loginLockedMessage;
  final String passkeySignInDialogErrorNotFound;
  final String passkeySignInDialogErrorNoPasskey;
  final String qrLoginScanConfirmTitle;
  final String qrLoginScanConfirmMessage;
  final String qrLoginScanConfirmButton;
  final String qrLoginInvalidQrError;
  final String qrLoginApproveError;
  final String qrLoginScanInstructionMessage;
  final String qrLoginScanInstructionButton;
  final String qrLoginScanButton;
  final String qrIssueDialogTitle;
  final String qrIssueDialogDescription;
  final String qrIssueExpiresHint;
  final String qrIssueRequestTitle;
  final String qrIssueRequestMessage;
  final String qrIssueAllow;
  final String qrIssueDeny;
  final String qrIssueApproved;
  final String qrIssueError;
  final String qrScanLoginButton;
  final String qrScanLoginInstructionMessage;
  final String qrScanLoginWaitingTitle;
  final String qrScanLoginWaitingMessage;
  final String qrScanLoginDenied;
  final String qrScanLoginRequestError;
  final String settingsPasskey;
  final String passkeyManagementListTitle;
  final String passkeyManagementEmptyMessage;
  final String passkeyManagementAddButton;
  final String passkeyManagementDeleteConfirmTitle;
  final String passkeyManagementDeleteConfirmMessage;
  final String passkeyManagementDeleteConfirmButton;
  final String passkeyManagementLastCredentialWarning;
  final String passkeyManagementAddError;
  final String passkeyManagementDeleteError;
  final String passkeyManagementRenameError;
  final String passkeyManagementNameDialogTitle;
  final String passkeyManagementNameDialogHint;
  final String passkeyManagementRenameTooltip;
  final String settingsQrLogin;
  final String settingsDeleteAccount;
  final String settingsSendKeyTitle;
  final String settingsSendKeyEnterToSend;
  final String settingsSendKeyCtrlEnterToSend;
  final String settingsSendKeySilentEnterToSend;
  final String settingsSendKeySilentCtrlEnterToSend;
  final String settingsAdvancedSectionTitle;
  final String settingsGroupLook;
  final String settingsGroupMotion;
  final String settingsGroupOperation;
  final String settingsGroupLanguageTime;
  final String settingsStickerSendModeTitle;
  final String settingsStickerSendModeLine;
  final String settingsStickerSendModeLineSubtitle;
  final String settingsStickerSendModeDiscord;
  final String settingsStickerSendModeDiscordSubtitle;
  final String settingsDraftSyncTitle;
  final String settingsDraftSyncSubtitle;
  final String downloadSavedToPhotos;
  final String downloadSavedToFolder;
  final String downloadFailed;
  final String settingsSuccessBannerTitle;
  final String settingsSuccessBannerSubtitle;
  final String settingsChatNameLineTitle;
  final String settingsChatNameLineSubtitle;

  final String back;

  final String friendSearchTitle;
  final String friendSearchHint;
  final String friendSearchLabel;
  final String friendSearchButton;

  /// Rhing Seed検索フォームの最初の一歩（検索）ボタン。相手が見つかったら
  /// カード選択を含む確認UIに切り替わり、[friendSearchButton]が送信ボタンに
  /// なる（2026-07-29追加）。
  final String friendSearchSearchButton;
  final String friendSearchNotFound;
  final String friendSearchSelf;
  final String friendRequestSent;
  final String friendRequestAlreadySent;
  final String friendRequestAlreadyFriends;
  final String friendRequestAccept;
  final String friendRequestDecline;
  final String userProfileCardSendRequest;
  final String userProfileCardAcceptRequest;
  final String userProfileCardRequestPending;

  /// [ProfileCardComposer]の未送信時のヒントテキスト（2026-09-24追加）。
  final String userProfileCardComposerHint;

  /// 友達申請のメッセージ欄の下に、箇条書きで出す注記（2026-10-31）。
  final String userProfileCardComposerOptionalNote;
  final String userProfileCardComposerLimitNote;

  /// [ProfileCardComposer]の、自分から送信済み・返答待ちの間のヒント
  /// テキスト（欄自体は消さずグレーアウトして表示する、2026-09-24追加）。
  final String userProfileCardComposerLockedHint;

  /// 相手からの友達申請が既に届いている状態で[ProfileCardComposer]の上に
  /// 表示する注記（送信すると承認扱いになることを明示する、2026-09-24追加）。
  final String userProfileCardAcceptNotice;
  final String friendRequestIncomingSubtitle;
  final String friendRequestOutgoingSubtitle;
  final String friendRequestRespondFailed;

  /// 友達申請に添える任意メッセージ（100文字まで）の入力欄ラベル
  /// （技術仕様書8.3レイヤー2、2026-09-07追加）。
  final String friendRequestMessageLabel;

  /// [sendFriendRequest] Cloud Functionsのレート制限（技術仕様書8.3レイヤー1）
  /// に引っかかった場合のエラーメッセージ。
  final String friendRequestRateLimited;

  /// クライアント側スパムチェック（技術仕様書8.3レイヤー3）で送信本文が
  /// キーワードに一致した際の警告ダイアログ一式。

  /// 技術仕様書8.4の期限付き自動停止（[[AppUser]]の`autoSuspendedUntil]）
  /// 中に表示する、解除までの目安時間を差し込む文言。運営の手動停止
  /// （[accountSuspendedMessage]、`autoSuspendedUntil`を持たない）とは
  /// 表示を分ける。
  final String Function(String remaining) accountSuspendedAutoUntilTemplate;

  final String conversationPin;
  final String conversationUnpin;
  final String conversationMute;
  final String conversationUnmute;
  final String conversationBlock;

  /// ブロックのスイッチの説明（2026-10-11追加）。
  final String conversationBlockHint;
  final String conversationUnblock;

  /// 相手の呼び名を自分の画面だけで指定する機能（2026-11-06）。
  final String contactAliasAction;
  final String contactAliasTitle;
  final String contactAliasHint;
  final String contactAliasDescription;
  final String contactAliasClear;
  final String Function(String name) contactAliasOriginalTemplate;
  final String conversationSortRecent;
  final String conversationSortKana;
  final String conversationSortUnreadFirst;
  final String conversationBlockedCannotSend;

  /// 語らい一覧の最新メッセージプレビューで、画像/動画/ファイル添付
  /// メッセージを表す簡易ラベル（2026-09-02追加）。
  final String talksListPreviewImage;

  /// 複数添付（2026-10-16）。
  final String talksListPreviewMulti;
  final String talksListPreviewVideo;
  final String talksListPreviewFile;
  final String conversationReadReceiptsDisable;
  final String conversationReadReceiptsEnable;
  final String conversationReadReceiptsDisableConfirmTitle;
  final String conversationReadReceiptsDisableConfirmMessage;
  final String conversationReadReceiptsDisableConfirmButton;
  final String conversationReadReceiptsProposeDisable;
  final String conversationReadReceiptsProposeEnable;
  final String conversationReadReceiptsBannerWaitingOff;
  final String conversationReadReceiptsBannerWaitingOn;
  final String Function(String senderLabel)
  conversationReadReceiptsBannerProposedOff;
  final String Function(String senderLabel)
  conversationReadReceiptsBannerProposedOn;
  final String conversationReadReceiptsBannerAcceptButton;
  final String conversationReadReceiptsBannerDeclineButton;
  final String conversationReadReceiptsBannerCancelButton;
  final String conversationProposeSeverance;
  final String severanceProposeDialogTitle;
  final String severanceProposeDialogMessage;
  final String severanceProposeButton;
  final String severanceAcceptDialogTitle;
  final String severanceAcceptDialogMessage;
  final String severanceAcceptButton;
  final String severanceBannerWaitingForOther;
  final String severanceBannerCancelButton;
  final String severanceBannerProposedByOther;
  final String severanceBannerDeclineButton;

  /// 提案を拒否された提案者に出すバナーの文言とボタン（2026-10-11追加）。
  final String severanceBannerDeclinedByOther;
  final String severanceBannerDeclinedOkButton;
  final String severanceBannerAcceptButton;
  final String readReceiptPopupTitle;
  final String reactionListPopupTitle;
  final String Function(int count) chatSelectionModeTitle;
  final String chatDeleteConfirmTitle;
  final String chatDeleteConfirmMessage;
  final String chatDeleteConfirmButton;
  final String chatReplyAction;
  final String chatEditAction;
  final String chatUnsendAction;
  final String chatReactAction;
  final String chatCopyAction;
  final String chatPartialCopyAction;
  final String chatSelectAction;
  final String chatPinAction;
  final String reportAction;
  final String reportUserAction;
  final String reportGroupAction;
  final String reportTitleMessage;
  final String reportTitleUser;
  final String reportTitleGroup;
  final String reportIntro;
  final String reportReasonLabel;
  final String reportReasonHarassment;
  final String reportReasonSpam;
  final String reportReasonSexual;
  final String reportReasonChildSafety;
  final String reportReasonViolence;
  final String reportReasonIllegal;
  final String reportReasonImpersonation;
  final String reportReasonOther;
  final String reportNoteHint;
  final String reportSubmit;
  final String reportSentTitle;
  final String reportSentBody;
  final String reportAlreadySentBody;
  final String reportFailed;
  final String reportTooMany;
  final String reportClose;
  final String chatUnpinAction;
  final String chatPinnedMessagesTooltip;
  final String chatPinnedMessagesEmpty;

  /// 範囲の要約（2026-12-25追加、管理者だけの試用）。
  final String chatSummaryAction;
  final String Function(int count) chatSummarySelectionModeTitle;
  final String chatSummaryCardTitle;
  final String chatSummaryLoading;
  final String chatSummaryNoText;
  final String chatSummaryTooLarge;
  final String chatSummaryRateLimited;
  final String chatSummaryTimeout;
  final String chatSummaryFailed;
  final String chatScreenshotAction;
  final String Function(int count) chatScreenshotSelectionModeTitle;
  final String chatScreenshotDialogTitle;
  final String chatScreenshotBlurCheckboxLabel;
  final String chatScreenshotConfirmButton;
  final String chatScreenshotErrorMessage;
  final String Function(int count) chatScreenshotSplitMessage;
  final String Function(int count, String path) chatScreenshotSavedMessage;
  final String Function(int count) chatScreenshotSavedToGalleryMessage;
  final String chatScreenshotOpenFolderAction;
  final String chatScreenshotPhotoPermissionDeniedMessage;
  final String chatEditedLabel;
  final String chatInputHint;
  final String announcementContactFormLabel;
  final String Function(String senderLabel) chatReplyingToLabel;

  /// 工房のカードのゴミ箱ボタンで出す削除確認（2026-10-11追加）。引数はカード名。
  final String Function(String cardName) workshopDeleteCardTitle;
  final String workshopDeleteCardBody;
  final String workshopDeleteCardButton;

  /// 工房のカードの並べ替えハンドルのツールチップ（2026-10-11追加）。
  final String workshopReorderTooltip;

  final String workshopFocalDone;
  final String workshopFocalReset;

  /// カード編集の「位置を調整」（背景・アイコンの領域編集を開く行・メニュー項目、2026-11-14）。
  final String workshopFocalBackgroundAdjust;
  final String workshopFocalIconAdjust;
  final String workshopFocalCancel;

  /// アイコンの背景色（透過PNGの透過部分に敷く色、2026-11-12）。
  final String workshopIconBackground;
  final String workshopIconBackgroundTransparent;
  final String workshopIconBackgroundCustom;
  final String workshopLayoutLabel;
  final String workshopLayoutBottomLeft;
  final String workshopLayoutBottomCenter;
  final String workshopLayoutTopLeft;
  final String workshopLayoutTopRight;
  final String workshopLayoutCenter;
  final String workshopLayoutBottomRight;
  final String workshopAlignLabel;
  final String workshopAlignStart;
  final String workshopAlignCenter;
  final String workshopAlignEnd;

  /// `@`メンションのサジェストの区分見出し・説明（2026-10-11追加）。
  final String mentionSectionMembers;
  final String mentionSectionRoles;

  /// 引数は広場の呼称（`Vocabulary.plaza`）。
  final String Function(String plaza) mentionEveryoneDescription;
  final String chatEditingLabel;
  final String chatUnsendConfirmTitle;
  final String chatUnsendConfirmMessage;
  final String chatUnsendConfirmButton;
  final String chatAttachFile;
  final String chatAttachImage;
  final String chatAttachVideo;
  final String chatAttachCapture;
  final String chatAttachPoll;
  final String chatNoStickersMessage;
  final String stickerPackNotFoundMessage;
  final String stickerSearchHint;

  /// ぺったんピッカーの「最近使った」タブの読み上げ・ツールチップ名。
  final String stickerRecentTab;
  final String settingsStickersSection;
  final String settingsManageOwnedStickers;

  /// 横丁のチップを消していて、ストア版で「購入済み」を開けない時の案内。
  final String settingsYokochoChipHidden;

  /// 未所持のぺったんをタップした時の案内（横丁へのリンクを出さないストア版）。
  final String stickerNotOwnedMessage;
  final String chatAttachmentTooLargeMessage;

  /// 1回に選べる添付の上限を超えた時の通知（2026-10-16）。
  final String Function(int max) chatAttachmentTooManyMessage;
  final String Function(int max) chatPendingTrayLimitMessage;
  final String chatPendingTrayRemoveTooltip;
  final String Function(int count) chatPendingTraySelectedCount;
  final String chatPendingTrayDeleteSelected;
  final String chatPendingTrayClearSelection;
  final String chatPendingTraySelectLabel;
  final String chatAttachmentBlockedExtensionMessage;
  final String chatAttachmentSendFailedMessage;
  final String chatResendAction;

  /// 画像・動画添付の送信中の進捗表示（2026-09-04追加）。
  final String Function(int percent) chatAttachmentUploadingLabel;

  /// ダウンロードボタンを押した時の確認ダイアログ（2026-10-16）。
  final String downloadConfirmTitle;
  final String Function(String fileName) downloadConfirmMessage;
  final String downloadConfirmButton;

  /// PDFビューア（`pdf_viewer_screen.dart`）: 開けなかった時の案内と、
  /// ダウンロードへの導線の文言。
  final String pdfOpenFailed;

  /// 画像・動画ビューアの右上のアイコンのツールチップ（転送・共有は今はアイコンのみ）。
  final String mediaForwardTooltip;
  final String mediaShareTooltip;
  final String forwardDialogTitle;
  final String forwardSearchHint;
  final String forwardPreviewTitle;
  final String forwardChooseHint;
  final String forwardConfirm;
  final String forwardNoResults;
  final String forwardRecent;
  final String forwardBack;
  final String forwardSending;
  final String forwardDone;
  final String forwardFailed;

  /// PDFのプレビューに添える総ページ数（例「12ページ」）。
  final String Function(int count) pdfPageCount;
  final String pdfDownloadAction;

  final String cancel;
  final String add;
  final String save;
  final String done;
  final String delete;

  /// 「もっと見る」で展開した一覧を再び閉じる為の汎用文言（フォント
  /// デザイン・ブロックしたユーザー一覧で共用、2026-09-16追加）。
  final String showLess;

  final String profileIconSection;
  final String profileBackgroundSection;

  /// ニックネーム欄の説明文。用語（呼び名／ニックネーム）を差し込む。
  final String Function(String nicknameTerm) profileNicknameHint;
  final String Function(String nicknameTerm) profileAddNickname;
  final String Function(String statusMessageTerm) profileAddStatusMessage;
  final String Function(String nicknameTerm) profileNicknameDialogTitle;
  final String Function(String nicknameTerm) profileNicknameDialogEditTitle;
  final String Function(String nicknameTerm) profileNicknameDialogHint;
  final String Function(String statusMessageTerm)
  profileStatusMessageDialogTitle;
  final String Function(String statusMessageTerm)
  profileStatusMessageDialogEditTitle;
  final String Function(String statusMessageTerm)
  profileStatusMessageDialogHint;
  final String profileSnsLinkSectionTitle;
  final String profileAddSnsLink;
  final String profileSnsLinkDialogTitle;
  final String profileSnsLinkDialogEditTitle;
  final String profileSnsLinkDialogHint;
  final String profileSnsLinkInvalidError;
  final String workshopSnsLinkFieldLabel;
  final String profileSaveError;
  final String profileIconUploadError;
  final String profileBackgroundUploadError;
  final String workshopCardNameLabel;
  final String workshopCardDialogTitleNew;
  final String workshopCardDialogTitleEdit;
  final String workshopFieldIcon;
  final String workshopFieldBackground;
  final String workshopChoiceNone;

  /// カードのフォントデザイン選択で、「なし」の代わりに出す選択肢（2026-10-29）。
  final String workshopFontChoiceSystem;
  final String workshopChoiceSelected;
  final String workshopChoiceSelect;
  final String workshopEmptyMaterialHint;
  final String fieldRequiredError;

  final String enmusubiInviteLinkTitle;
  final String enmusubiInviteLinkDescription;
  final String enmusubiCopyLink;
  final String enmusubiQrTitle;
  final String enmusubiQrDescription;
  final String enmusubiScanButton;
  final String enmusubiScanScreenTitle;

  final String inviteScreenTitle;

  /// 招待リンク/QRコードから開いた確認画面の説明文。相手のRhing Seedを差し込む。
  final String Function(String rhingSeed) inviteConfirmDescriptionTemplate;
  final String inviteScreenSendButton;
  final String inviteScreenGoHome;
  final String inviteScreenInvalid;

  final String groupMenuProfileCard;
  final String groupMenuMemberList;
  final String groupMenuCreateInvite;
  final String groupMenuManageRoles;

  /// 広場の設定の「権限の管理」項目名・ダイアログ見出し（2026-10-10追加）。
  final String groupMenuManagePermissions;
  final String groupPermissionMatrixHint;

  /// コンピューター版（左にロール、右に権限の2ペイン）用のヒント文。
  final String groupPermissionMatrixHintWide;
  final String groupPermissionColumnOwner;
  final String groupPermissionColumnEveryone;
  final String groupMenuOpenSettings;
  final String groupMenuLeave;

  final String groupRoleListEmpty;
  final String groupRoleCreateDialogTitle;
  final String groupRoleEditDialogTitle;
  final String groupRoleDialogNameLabel;
  final String groupRoleColorInvalid;

  /// 色のhex入力欄の横に置く「色を設定しない」チェックボックス。
  final String groupRoleColorNone;

  /// ロール編集ダイアログの権限チェックボックス群のセクション見出し。
  final String groupRolePermissionsLabel;

  /// 権限1件分の表示ラベル（[GroupPermission]の定数を渡す）。
  final String Function(String permission) groupPermissionLabel;

  /// 基準ロール（全員に自動適用、削除・名前変更不可）の編集ダイアログに出す注記。
  final String groupMenuEmojis;
  final String emojiManageTitle;
  final String Function(int used, int limit) emojiSlotsUsed;
  final String emojiAddButton;
  final String emojiPickImageButton;
  final String emojiNameLabel;
  final String emojiSectionGroup;
  final String emojiSectionStandard;
  final String emojiSectionRecent;

  /// Unicodeの9グループの名前（`EmojiGroup`の順）。
  final List<String> emojiGroupNames;
  final String emojiSearchHint;
  final String emojiPickerEmpty;
  final String emojiNameHelp;
  final String emojiRenameTitle;
  final String Function(String name) emojiDeleteConfirm;
  final String emojiEmpty;
  final String emojiErrorFull;
  final String emojiErrorDuplicate;
  final String emojiErrorNoPermission;
  final String emojiErrorGeneric;
  final String emojiSaveButton;
  final String emojiCancelButton;
  final String emojiDeleteButton;
  final String emojiPickerTabLabel;
  final String emojiCropTitle;
  final String emojiCropHint;
  final String emojiCropChangeImage;
  final String emojiCropConfirm;
  final String emojiErrorUnavailable;
  final String emojiNameInvalid;
  final String groupRoleEveryoneNote;

  /// 通話中に映像をオンにできなかった時の注意書き（2026-11-03）。
  final String callVideoFailed;

  /// 通話のBGM（2026-11-03、Webのみ）。曲はこの端末内に登録し、サーバーには送らない。
  final String callBgmTitle;
  final String callBgmAdd;
  final String callBgmEmpty;
  final String Function(String title) callBgmOtherPlaying;
  final String callBgmVolume;
  final String callBgmStop;
  final String callBgmRemove;
  final String callBgmAddFailed;
  final String Function(int count) callBgmSelectedCount;
  final String callBgmSelectAll;
  final String callBgmClearSelection;
  final String callBgmDeleteSelected;
  final String Function(int number) callBgmDisc;
  final String callBgmTabAlbums;
  final String callBgmTabArtists;
  final String callBgmRewind10;
  final String callBgmForward10;
  final String callBgmVolumeDown;
  final String callBgmVolumeUp;
  final String callScreenShare;
  final String callScreenShareStop;
  final String callScreenDeliveryFailed;
  final String callScreenShareAndroidAudioNote;
  final String callScreenShareLinuxNote;
  final String callScreenShareLinuxNoMonitor;
  final String callScreenDeliveryRetry;
  final String callScreenShareChange;
  final String callScreenShareQuality;
  final String callScreenShareFps;
  final String callScreenShareResolution;
  final String callScreenShareAudio;
  final String callScreenShareKiwami;
  final String callScreenShareKiwamiOnly;
  final String callScreenShareNoAudio;
  final String callScreenShareAudioHint;
  final String callScreenShareAudioOnly;
  final String callScreenShareMuteMic;
  final String callScreenShareVolume;
  final String callScreenShareHint;
  final String callScreenShareYourScreen;
  final String callScreenSharingNow;

  /// 自分の共有のプレビューの切り替え（Android、2026-11-16）。
  final String callScreenPreviewLiveTooltip;
  final String callScreenPreviewStillTooltip;

  /// 他のアプリにマイクを奪われている人のウィンドウに出す表示（2026-11-16）。
  final String callMicUnavailableLabel;

  /// 自分のマイクが他のアプリに奪われている間、通話画面に出す案内。
  final String callMicUnavailableBanner;

  /// 通話に入る時に、他のアプリがマイクを使っていた場合の注意。
  final String callMicBusyAtJoinBanner;
  final String callVolume;
  final String callScreenShareReceiving;
  final String callScreenShareReceiveFailed;
  final String settingsMicDenoiseTitle;
  final String settingsMicDenoiseDescription;
  final String callIncomingVoice;
  final String callIncomingVideo;
  final String callBgmTabFavorites;
  final String callBgmFavoriteAdd;
  final String callBgmFavoriteRemove;
  final String callBgmFavoritesEmpty;
  final String callBgmFavoriteSelected;
  final String callBgmUnfavoriteSelected;
  final String callBgmUnknownArtist;
  final String callBgmArtistPhotoSet;
  final String callBgmArtistPhotoChange;
  final String callBgmArtistPhotoRemove;
  final String callBgmAddFolder;
  final String Function(int done, int total) callBgmImporting;
  final String callBgmNoAudioInFolder;
  final String callBgmNothingPlaying;
  final String Function(String time) callBgmTotalDuration;
  final String callBgmPrevious;
  final String callBgmNext;
  final String callBgmPause;
  final String callBgmResume;
  final String callBgmAllTracks;
  final String callBgmAlbumNameHint;

  /// 曲の検索ボックス（2026-11-16）。
  final String callBgmSearchHint;
  final String callBgmSearchNoResults;
  final String callBgmSearchClear;
  final String callBgmRename;
  final String callBgmDeleteAlbum;
  final String callBgmNoAlbum;
  final String callBgmPlayAll;
  final String callBgmOrderInOrder;
  final String callBgmOrderNextAlbum;
  final String callBgmOrderShuffle;
  final String callBgmOrderRepeatOne;
  final String callBgmHeadphones;
  final String Function(int count) callBgmTrackCount;
  final String Function(String title, String position) callBgmResumeLast;
  final String callBgmBack;
  final String callBgmAlbumEmpty;
  final String callBgmCreate;
  final String callBgmTabPlaylists;
  final String callBgmNewPlaylist;
  final String callBgmPlaylistNameHint;
  final String callBgmDeletePlaylist;
  final String callBgmPlaylistEmpty;
  final String callBgmPlaylistsNone;
  final String callBgmAddToPlaylist;
  final String callBgmRemoveFromPlaylist;
  final String callSoundboardAdd;
  final String callSoundboardEmpty;
  final String callSoundboardAddFailed;
  final String callSoundboardTooLarge;
  final String callSoundboardFull;
  final String callSoundboardMine;
  final String callSoundboardShared;
  final String callSoundboardVolume;
  final String callSoundboardSearchHint;
  final String callSoundboardUploadTitle;
  final String callSoundboardEditTitle;
  final String callSoundboardFile;
  final String callSoundboardChooseFile;
  final String callSoundboardBrowse;
  final String callSoundboardName;
  final String callSoundboardNameHint;
  final String callSoundboardCancel;
  final String callSoundboardUpload;
  final String callSoundboardSave;
  final String callSoundboardNoResults;
  final String groupRoleDeleteConfirmTitle;
  final String groupRoleDeleteConfirmButton;
  final String groupRoleNoneLabel;
  final String groupRolePickerTitle;

  /// ロール編集ダイアログ内、そのロールを付与するメンバーを選ぶセクションの見出し。
  final String groupRoleMembersLabel;

  /// メンバー選択セクションの「全員に付与」一括選択チェックボックス。
  final String groupRoleAssignAllLabel;

  /// 参加した人へ自動で付けるロールにする、のチェック（2026-12-22）。
  final String groupRoleJoinLabel;

  /// ロールの優先順位（呼び名の色を決める順序）並べ替え画面のタイトル。
  final String groupRolePriorityTitle;
  final String groupRolePriorityHint;

  /// 寄合ハンバーガーメニューの「この寄合の色優先順位を設定」項目。
  final String groupRoomRolePriorityMenuItem;

  /// 寄合毎の優先順位上書きを解除し、広場全体の設定に戻すボタン。
  final String groupRoomRolePriorityResetButton;

  /// 寄合ハンバーガーメニューの「この寄合の投稿権限を設定」項目。
  final String groupRoomPostOverrideMenuItem;

  /// 寄合ごとの投稿の上書きダイアログの見出し。
  final String groupRoomPostOverrideTitle;

  /// 投稿の上書きダイアログの説明。
  final String groupRoomPostOverrideHint;

  /// 投稿の上書きで、そのロールに何も指定しない選択肢。
  final String groupRoomPostOverrideInherit;

  /// 投稿の上書きの「許可」。
  final String groupRoomPostOverrideAllow;

  /// 投稿の上書きの「禁止」。
  final String groupRoomPostOverrideDeny;

  /// 投稿が禁止されている人に、送信欄の代わりに出す案内。
  final String groupRoomPostDenied;

  /// 広場のハンバーガーメニュー、単一モードから複数モードへの切り替え項目
  /// （`Group.roomsEnabled`、2026-07-29追加）。
  final String groupMenuEnableMultipleRooms;

  /// 一対のハンバーガーメニュー、単一モードから複数モードへの切り替え項目
  /// （`DirectMessage.roomsEnabled`、2026-07-29追加）。
  final String dmMenuEnableMultipleRooms;

  /// 広場全体設定ポップアップの、通知オフのデフォルト値トグル
  /// （2026-07-29追加、寄合毎に「この寄合独自の設定」で上書き可能）。
  final String groupSettingsDefaultMuteLabel;
  final String groupSettingsDefaultMuteHint;

  /// 広場全体設定ポップアップの、既読機能オン/オフのデフォルト値トグル。
  final String groupSettingsDefaultReadReceiptsLabel;
  final String groupSettingsDefaultReadReceiptsHint;

  /// 既読を人数のみ表示にする設定（広場全体の既定・寄合のメニュー、2026-11-14）。
  final String readReceiptsCountOnlyLabel;
  final String readReceiptsCountOnlyHint;
  final String groupRoomReadReceiptsCountOnly;
  final String groupRoomReadReceiptsShowNames;

  /// 新しく加入した人に、加入前のメッセージを見せるかの設定（2026-10-08追加）。
  final String groupSettingsHistoryVisibleLabel;
  final String groupSettingsHistoryVisibleHint;

  /// 寄合のメニュー項目（「この寄合独自の設定」がオンの間だけ表示）。現在の
  /// 有効値と反対の操作を文言にする。
  final String groupRoomHistoryVisibleShow;
  final String groupRoomHistoryVisibleHide;

  /// 受信Webhook（bot・API段階1、2026-10-10追加）の管理画面の文言。
  final String webhookMenuLabel;
  final String webhookTitle;
  final String webhookDescription;
  final String webhookEmpty;
  final String webhookCreateButton;
  final String webhookNameLabel;
  final String webhookRoomLabel;
  final String webhookCreateConfirm;
  final String webhookCreatedTitle;
  final String webhookUrlOnceWarning;
  final String webhookCopyUrl;
  final String webhookCopied;
  final String webhookCurlLabel;
  final String webhookDeleteTitle;
  final String webhookDeleteBody;
  final String webhookDeleteConfirm;
  final String Function(String when) webhookLastUsed;
  final String webhookNeverUsed;
  final String webhookCreateFailed;

  /// bot API（段階2a、2026-11-09）の管理画面の文言。
  final String botCreate;
  final String botNameLabel;
  final String botCreatedTitle;
  final String botTokenOnceWarning;
  final String botCopyToken;
  final String botCopied;
  final String botRotate;
  final String botDelete;
  final String botDeleteTitle;
  final String botDeleteBody;
  final String botFailed;
  final String botUsageTitle;
  final String botUsageStep1;
  final String botUsageStep2;
  final String botUsageStep3;
  final String botUsageAdvanced;
  final String botUsageMore;
  final String botApiLabel;
  final String Function(String) chatBotAddedNotice;
  final String Function(String) chatBotRemovedNotice;
  final String assistantTitle;
  final String assistantDescription;

  /// AI連携の投稿の送信者名の横に出すラベルとアイコンの角のマーク（BOTではなくAI）。
  final String aiBadgeLabel;
  final String assistantCreate;

  /// 寄合ハンバーガーメニュー最下部の「この寄合独自の設定」トグル。ONの間、
  /// 通知・既読・ロールの優先順位を広場全体の設定より優先してこの寄合だけ
  /// 個別に設定出来る（`Room.customSettingsEnabled`、2026-07-29追加）。
  final String groupRoomCustomSettingsLabel;
  final String groupRoomCustomSettingsHint;

  /// 一対のハンバーガーメニュー、`DmSettingsPopup`を開く項目
  /// （2026-09-13追加、`GroupSettingsPopup`の`groupMenuOpenSettings`に相当）。
  final String dmMenuOpenSettings;

  /// `DmSettingsPopup`のヘッダータイトル（2026-09-13追加、
  /// `groupSettingsTooltip`に相当）。
  final String dmSettingsTooltip;

  /// 寄合機能トグルがオンのまま無効化されている（オフに戻せない）ことを
  /// 説明する文言。寄合が2件以上ある間はオフに出来ない（一対・広場共通、
  /// 2026-09-14追加、以前の「単一には戻せません」等の個別文言から統合）。
  final String roomModeToggleLockedHint;

  /// 会話（一対・広場）毎に使うプロフィールカードを選ぶピッカーのラベル
  /// （`AppUser.conversationProfileCardId`、2026-07-29追加）。広場参加・
  /// 友達申請3系統・全体設定の計5箇所で共通して使う。
  final String profileCardPickerLabel;

  /// [profileCardPickerLabel]のピッカーで「標準（[AppUser.activeProfileCardId]）
  /// を使う」ことを表す選択肢のラベル。
  final String profileCardPickerStandardOption;

  /// [profileCardPickerStandardOption]の、現在の標準カードの名前が分かって
  /// いる場合の表示（例:「標準（いい）」）。標準として選べるカードと、同名の
  /// カードそのものを選ぶ選択肢が並んで見え、重複しているように見える指摘を
  /// 受けて追加（2026-08-05）。「標準」自体（今後デフォルトを変えれば自動で
  /// 追従する）と「そのカードに固定」という意味の違いは変えず、表示だけ
  /// 現在の解決結果を分かりやすくする。
  final String Function(String cardName)
  profileCardPickerStandardOptionWithName;

  /// 身だしなみ＞工房内、会話毎のプロフィールカード割り当て一覧セクションの
  /// タイトル（2026-07-29追加、2026-08-02に設定＞語らいから工房へ移動）。
  final String settingsProfileCardAssignmentTitle;

  /// 上記セクションのタイトル直下に添える一言説明。「相手のカードを選ぶ」
  /// 機能だと誤解されやすい為、自分が使うカードを選ぶ機能であることを
  /// 明示する（2026-07-30追加）。工房移動後は「標準カード以外を使う語らいだけ
  /// 表示する」絞り込みの説明も兼ねる（2026-08-02更新）。
  final String settingsProfileCardAssignmentHint;

  /// 上記セクションで、標準以外のカードを使っている語らいが1件も無い場合に
  /// 表示する文言（2026-08-02更新、絞り込み後の空状態）。
  final String settingsProfileCardAssignmentEmpty;

  /// 各会話（一対のハンバーガーメニュー・広場の全体設定）から直接開く、
  /// その会話で自分が使うプロフィールカードを選ぶメニュー項目・ダイアログ
  /// タイトルの両方に使う（2026-07-30追加、`ConversationProfileCardDialog`）。
  final String conversationProfileCardMenuLabel;
  final String dmPartnerProfileCardMenuLabel;

  /// 工房の会話毎のプロフィールカードセクションにある＋ボタンで開く、
  /// 対象の語らいを選ぶダイアログのタイトル。
  final String workshopConversationCardAddDialogTitle;

  /// 上記ダイアログで、選べる語らい（まだ標準カードのままの語らい）が
  /// 1件も無い場合に表示するメッセージ（バナー）。
  final String workshopConversationCardAddEmpty;

  /// 上記ダイアログ内の、名前で絞り込む検索ボックスのヒント文言。
  final String workshopConversationCardSearchHint;

  /// サイドバーの「広場自体の設定」アイコンのツールチップ。
  final String groupSettingsTooltip;

  /// 長の譲渡メニュー項目・確認ダイアログ。
  final String groupTransferOwnershipMenuItem;
  final String groupTransferOwnershipConfirmTitle;
  final String groupTransferOwnershipConfirmMessage;
  final String groupTransferOwnershipConfirmButton;

  final String groupProfileCardNameLabel;
  final String groupProfileCardDescriptionLabel;

  final String groupMemberListTitle;
  final String groupMemberListPendingSection;

  /// 承認出来る人に出す、参加リクエスト件数のバナー文言（2026-10-11追加）。
  final String Function(int count) joinRequestBannerLabel;
  final String groupMemberListMembersSection;

  final String groupInviteDialogTitle;
  final String groupInviteDialogDescription;

  final String groupLeaveConfirmTitle;
  final String groupLeaveConfirmMessage;
  final String groupLeaveButton;
  final String groupLeaveOwnerError;

  /// 広場を丸ごと削除する機能（2026-08-02追加、長のみ）のメニュー項目
  /// ラベル。複数モードの全体設定（`GroupSettingsPopup`）・単一モードの
  /// ハンバーガーメニューの両方で使う。
  final String groupDeleteMenuLabel;
  final String groupDeleteConfirmTitle;
  final String groupDeleteConfirmMessage;
  final String groupDeleteButton;

  final String groupJoinScreenTitle;
  final String groupJoinInvalid;
  final String groupJoinAlreadyMember;
  final String groupJoinPending;

  /// 参加リクエストが却下された時の、広場の画面上部のバナーと一覧の補足、削除ボタン。
  final String groupJoinDeclined;
  final String groupJoinDeclinedSubtitle;
  final String groupJoinDismissButton;

  /// 参加確認画面の説明文。広場名を差し込む。
  final String Function(String groupName) groupJoinDescriptionTemplate;

  /// 承認が不要な広場（`GroupInvitePreview.requiresApproval == false`）用の説明文。
  final String Function(String groupName)
  groupJoinNoApprovalDescriptionTemplate;
  final String groupJoinRequestButton;

  /// 承認不要の広場で、直ぐ参加するボタン（2026-10-11追加）。
  final String groupJoinNowButton;

  /// 広場の設定: 参加に長の承認が必要か（2026-10-11追加）。
  final String groupSettingsRequiresApprovalLabel;
  final String groupSettingsRequiresApprovalHint;
  final String groupJoinRequestSent;
  final String groupJoinOpenGroup;
  final String groupJoinRetry;

  /// アカウント削除の選択ポップアップのタイトル。
  final String settingsDeleteAccountConfirmTitle;

  /// 30日間の復元猶予期間を経る通常削除の選択肢カードのタイトル。
  final String settingsDeleteAccountGraceOption;
  final String settingsDeleteAccountGraceOptionSubtitle;

  /// 30日間の復元猶予期間を経ない、即時削除（復元不可）の選択肢カードの
  /// タイトル（操作行ラベルにも流用）。
  final String settingsDeleteAccountImmediate;
  final String settingsDeleteAccountImmediateOptionSubtitle;

  /// アカウント削除の選択ポップアップの「やめる」ボタン。
  final String settingsDeleteAccountCancelButton;

  /// 長を務める広場が残っている間、アカウント削除（通常・即時どちらも）を
  /// 先に進ませない為のガードダイアログの文言（2026-08-02追加）。
  final String accountDeleteOwnerGuardTitle;

  /// 対象の広場が1件以上ある場合に表示する説明文。
  final String accountDeleteOwnerGuardMessage;

  /// 全ての広場を譲渡し終えた（対象0件になった）場合に表示する文言。
  final String accountDeleteOwnerGuardCleared;

  /// 対象0件の時だけ押せる「続ける」ボタンのラベル。
  final String accountDeleteOwnerGuardContinue;

  final String accountRestoreTitle;

  /// 復元プロンプトの説明文。残り日数を差し込む。
  final String Function(int remainingDays) accountRestoreMessage;
  final String accountRestoreButton;
  final String accountRestoreSignOutButton;

  /// アカウント停止中（[AccountStatus.suspended]）に表示する画面の文言
  /// （2026-08-12追加）。管理者による停止の為、[AccountRestoreScreen]と
  /// 違い自己解除の手段は用意しない。
  final String accountSuspendedTitle;
  final String accountSuspendedMessage;
  final String accountSuspendedSignOutButton;

  /// 既存ユーザーの住人データ取得・パースに失敗した際に表示する画面の
  /// 文言（2026-09-24追加、`AuthGate`参照）。取得失敗を新規ユーザーと
  /// 誤判定して新規登録フローに送り込むとデータ上書き事故になる為、
  /// エラー時はこの画面で再試行を促す。
  final String authLoadErrorTitle;
  final String authLoadErrorMessage;
  final String authLoadErrorRetryButton;
  final String authLoadErrorSignOutButton;

  /// アカウント削除通知メッセージの文言。相手のRhing Seedを差し込む。
  final String Function(String label) chatAccountDeletedNotice;
  final String chatAccountDeletedDeleteConversationPrompt;
  final String chatAccountDeletedYesButton;
  final String chatAccountDeletedNoButton;
  final String chatAccountDeletedConfirmTitle;
  final String chatAccountDeletedConfirmButton;

  /// メッセージ一覧を一番上まで遡り、これ以上古い履歴が無い場合に表示する
  /// 終端表示（2026-08-20追加、1日単位ページネーション）。
  final String chatNoMoreHistory;

  /// 寄合追加ダイアログのタイトル。用語（「寄合」等）を差し込む。
  final String Function(String term) roomListAddDialogTitle;
  final String roomListAddButton;

  /// 寄合削除の確認ダイアログのタイトル。用語（「寄合」等）を差し込む。
  final String Function(String term) roomListDeleteConfirmTitle;
  final String roomListDeleteConfirmButton;

  /// 寄合の名前変更メニュー項目・ダイアログタイトルの両方に使う。
  final String Function(String term) roomRenameLabel;

  /// ハンバーガーメニューの「寄合を削除」項目（2026-07-30追加、寄合一覧の
  /// ごみ箱アイコンの代わり）。用語（「寄合」等）を差し込む。
  final String Function(String term) roomMenuDeleteLabel;

  /// 最後の1つの寄合を削除しようとした時のエラー表示（バナー）。
  final String roomDeleteLastRoomError;

  /// ハンバーガーメニューの「寄合機能を無くす」項目（2026-09-07追加、寄合が
  /// 単一モードの語らいに限り「寄合の名前を変更」の直下に表示）。押すと
  /// 寄合の名前変更・削除・複数化のメニュー項目を非表示にし、Discordの
  /// 一対一DMのような単純な会話に変換する。用語（「寄合」等）を差し込む。
  final String Function(String term) roomFeatureDisableLabel;

  /// 上記で無効化した後、同じ場所に代わりに表示する「元に戻す」項目。
  final String Function(String term) roomFeatureEnableLabel;

  /// 一対のハンバーガーメニューの「削除」項目。相手がアカウントを削除した
  /// 通知に「いいえ」と答えた後（又は未応答のまま）でも、いつでもここから
  /// 削除出来る。用語（「一対」等）を差し込む。
  final String Function(String term) dmMenuDeleteConversation;

  // 寄合単位の共有アルバム機能（2026-08-30追加）。
  final String chatAddToAlbumAction;
  final String albumButtonTooltip;
  final String albumListTitle;
  final String albumListEmptyMessage;
  final String albumCreateButtonLabel;
  final String albumCreateDialogTitle;
  final String albumNameFieldHint;
  final String albumDeleteAction;
  final String albumDeleteConfirmTitle;
  final String albumDeleteConfirmMessage;
  final String Function(int count) albumItemCountLabel;
  final String albumRemoveItemAction;
  final String albumRemoveItemConfirmTitle;
  final String albumRemoveItemConfirmMessage;
  final String albumPickerTitle;
  final String albumPickerCreateNewOption;
  final String albumAddedSnackbarMessage;
  final String albumAddFailedSnackbarMessage;

  /// アルバムへの追加元を選ぶポップアップ（端末/メッセージ）と、メッセージから
  /// 選ぶ画面（2026-09-26追加）。
  final String albumAddSourceDeviceLabel;
  final String albumAddSourceMessageLabel;
  final String albumMessagePickerTitle;
  final String albumMessagePickerEmptyMessage;
  final String commonCreate;

  // 寄合単位の共有カレンダー機能（2026-09-01追加）。
  final String calendarFullScreenTitle;

  /// カレンダーボタンのドロップダウン（今後の予定の一覧）の空表示と、月表示を開くボタン。
  final String calendarPopupEmptyMessage;
  final String calendarOpenMonthTooltip;
  final String calendarTodayButton;
  final String calendarCreateDialogTitle;
  final String calendarEditDialogTitle;
  final String calendarTitleFieldHint;
  final String calendarDescriptionFieldHint;
  final String calendarLocationFieldHint;
  final String calendarAllDayLabel;
  final String calendarStartLabel;
  final String calendarEndLabel;
  final String calendarDeleteAction;
  final String calendarDeleteConfirmTitle;
  final String calendarDeleteConfirmMessage;

  /// 予定詳細ダイアログの出欠状況セクション見出し（2026-09-02追加）。
  final String calendarRsvpSectionTitle;
  final String calendarRsvpStatusAttending;
  final String calendarRsvpStatusNotAttending;
  final String calendarRsvpStatusLate;
  final String calendarRsvpStatusUndecided;
  final String calendarRsvpStatusNoResponse;
  final String calendarRsvpNoteFieldHint;
  final String calendarRsvpMySectionTitle;
  final String calendarRsvpSaveButton;

  /// 予定追加通知メッセージ（`contentType: 'calendarEventCreated'`）の固定
  /// ラベル（2026-09-04追加）。実際の予定タイトルはメッセージの本文
  /// （`Message.content`）に別途表示される。
  final String calendarEventCreatedMessageLabel;
  final String calendarEventCreatedMessageConfirmAction;

  /// 通知カードの対象（予定・日程調整・投票・ノート）が削除済みの時に添える言葉。
  final String noticeTargetDeletedLabel;
  final String Function(String eventTitle) calendarTaskBannerLabel;

  /// 予定作成ポップアップの参加確認トグル（2026-09-02追加）。
  final String calendarRsvpEnabledLabel;
  final String calendarRsvpPerDayLabel;

  /// 回答期限（2026-09-04追加）。
  final String calendarRsvpDeadlineLabel;
  final String calendarRsvpDeadlineNoneLabel;
  final String calendarRsvpDeadlinePassedLabel;
  final String calendarRsvpDeadlinePassedNotice;
  final String calendarSyncStatusPendingLabel;
  final String calendarSyncStatusSyncedLabel;
  final String calendarSyncStatusFailedLabel;
  final String calendarSyncStatusSkippedLabel;
  final String calendarSyncOptInDialogTitle;
  final String calendarSyncOptInDialogMessage;
  final String calendarSyncOptInAcceptButton;
  final String calendarSyncOptInDeclineButton;
  final String settingsGoogleCalendarSyncSectionTitle;
  final String settingsGoogleCalendarSyncLabel;
  final String settingsGoogleCalendarSyncDisconnectAction;
  final String settingsGoogleCalendarSyncDisconnectConfirmTitle;
  final String settingsGoogleCalendarSyncDisconnectConfirmMessage;
  final String calendarSyncSetupIncompleteError;

  /// Googleカレンダー風デザイン刷新（2026-09-11追加）。
  final String calendarSearchTooltip;
  final String calendarSearchHint;
  final String calendarSearchEmptyLabel;
  final String Function(int count) calendarMoreEventsLabel;

  /// 予定/日程調整の種類（カテゴリ）機能（2026-09-11追加）。
  final String calendarCategorySettingsTooltip;
  final String calendarCategoryListTitle;
  final String calendarWeekStartLabel;
  final String calendarEndBeforeStartError;
  final String calendarWeekStartSunday;
  final String calendarWeekStartMonday;
  final String calendarSystemLabel;
  final String calendarSystemFollowGlobal;
  final String calendarSystemGregorian;
  final String calendarSystemJapanese;
  final String calendarSystemNote;
  final String holidayKindPublic;
  final String holidayKindObservance;
  final String holidayKindReligious;
  final String holidaySettingsTitle;
  final String holidayRegionJapan;
  final String holidayObservancesLabel;
  final String holidayReligionChristian;
  final String holidayReligionBuddhist;
  final String calendarSettingsFolderTitle;
  final String calendarSettingsDefaultNote;
  final String calendarSettingsThisChatTitle;
  final String calendarCategoryListEmpty;
  final String calendarCategoryCreateDialogTitle;
  final String calendarCategoryEditDialogTitle;
  final String calendarCategoryDialogNameLabel;
  final String calendarCategoryColorInvalid;
  final String calendarCategoryDeleteConfirmTitle;
  final String calendarCategoryDeleteConfirmButton;
  final String calendarCategoryNoneLabel;
  final String calendarCategoryPickerLabel;

  /// 日付クリック時の「予定追加/日程調整」選択ダイアログ（2026-09-05追加）。
  final String calendarAddChoiceDialogTitle;
  final String calendarAddChoiceEventOption;
  final String calendarAddChoiceEventSubtitle;
  final String calendarAddChoiceCoordinationOption;
  final String calendarAddChoiceCoordinationSubtitle;

  /// 日程調整（複数候補日への○/△/×投票）機能、2026-09-05追加。
  final String scheduleCoordinationCreateDialogTitle;
  final String scheduleCoordinationAddCandidateButton;
  final String scheduleCoordinationCandidatePickerTitle;
  final String Function(int count) scheduleCoordinationCandidateCountLabel;
  final String scheduleCoordinationVoteYes;
  final String scheduleCoordinationVoteMaybe;
  final String scheduleCoordinationVoteNo;
  final String scheduleCoordinationCandidatesSectionTitle;
  final String scheduleCoordinationCreatedMessageLabel;
  final String scheduleCoordinationCreatedMessageConfirmAction;
  final String Function(String title) scheduleCoordinationTaskBannerLabel;
  final String scheduleCoordinationFinalizeAction;
  final String scheduleCoordinationFinalizeConfirmTitle;
  final String scheduleCoordinationFinalizeConfirmMessage;
  final String Function(String dateLabel) scheduleCoordinationFinalizedLabel;
  final String scheduleCoordinationOpenEventAction;
  final String scheduleCoordinationDeleteAction;
  final String scheduleCoordinationDeleteConfirmTitle;
  final String pollCreateDialogTitle;
  final String pollQuestionFieldHint;
  final String pollOptionFieldHint;
  final String pollModeOptionsLabel;
  final String pollModeMaruBatsuLabel;
  final String pollAddOptionButton;
  final String pollSetDeadlineCheckboxLabel;
  final String pollAllowMultipleChoicesCheckboxLabel;
  final String pollAnonymousCheckboxLabel;
  final String pollAllowAddingOptionsCheckboxLabel;
  final String pollMinimumOptionsError;
  final String pollCreatedMessageLabel;
  final String pollCreatedMessageConfirmAction;
  final String Function(String title) pollTaskBannerLabel;

  /// タスクバナー項目の長押しメニュー（`task_banner.dart`）で使う。予定/
  /// 日程調整/投票のどの種別でも共通の文言（2026-09-10追加）。
  final String taskBannerHideConfirmTitle;
  final String taskBannerHideConfirmMessage;
  final String taskBannerHideAction;

  final String pollVoteButton;
  final String pollChangeVoteButton;
  final String pollAnonymousNotice;
  final String pollDeleteAction;
  final String pollDeleteConfirmTitle;
  final String pollListTitle;
  final String pollListEmptyMessage;
  final String Function(int count) pollResponseCountLabel;
  final String pollClosedBadgeLabel;
  final String pollSingleChoiceHint;
  final String pollMultipleChoiceHint;
  final String Function(Duration remaining) pollRemainingTimeLabel;
  final String noteCreatedMessageLabel;
  final String noteCreatedMessageOpenAction;
  final String noteListTitle;
  final String noteListEmptyMessage;
  final String noteUntitledLabel;
  final String noteTitleFieldHint;
  final String noteTypeMarkdownLabel;
  final String noteTypeJamLabel;
  final String noteJamTextHint;
  final String noteDrawClearConfirm;
  final String noteDrawClearStrokesConfirm;
  final String noteDrawClearConfirmButton;
  final String noteDrawNothingToExport;
  final String noteDrawColorHint;
  final String noteDownloadFailed;
  final String noteDownloadDefaultName;
  final String noteDeleteAction;
  final String noteDeleteConfirmTitle;
  final String noteMenuHeading2;
  final String noteMenuHeading1;
  final String noteMenuBold;
  final String noteMenuStrikethrough;
  final String noteMenuCode;
  final String noteMenuLink;
  final String noteMenuUndo;
  final String noteMenuRedo;
  final String noteMenuHeading3;
  final String noteMenuBulletedList;
  final String noteMenuNumberedList;
  final String noteMenuQuote;
  final String noteMenuAttachment;
  final String noteMenuImage;
  final String noteMenuVideo;
  final String noteMenuAudio;
  final String noteMenuFile;
  final String noteMenuEmbed;
  final String noteMenuTable;
  final String noteMenuDivider;
  final String noteMenuTableOfContents;
  final String noteSelectionCut;
  final String noteSelectionCopy;
  final String noteSelectionPaste;
  final String noteInsertTooltip;
  final String noteModeToReadLabel;
  final String noteModeToEditLabel;
  final String scheduledSendOptionSilent;
  final String scheduledSendOptionSchedule;
  final String scheduledPickerHelp;
  final String Function(String when) scheduledChipLabel;
  final String Function(int count) scheduledListMenuLabel;
  final String scheduledListTitle;
  final String scheduledListEmpty;
  final String scheduledRescheduleAction;
  final String scheduledCancelAction;
  final String scheduledCancelConfirm;
  final String scheduledFailedNotMember;
  final String scheduledFailedMissing;
  final String scheduledFailedInvalid;
  final String Function(int max) scheduledLimitReached;
  final String scheduledTimeTooSoon;
  final String deadlineInPastError;
  final String scheduledAdded;
  final String scheduledAttachmentKind;
  final String scheduledEditAction;
  final String scheduledEditTitle;
  final String scheduledEditHint;
  final String scheduledEditEmpty;
  final String scheduledEditFailed;
  final String noteSelectedPrefix;
  final String noteCharsUnit;
  final String noteBlockMoveTooltip;
  final String noteEmbedUrlPromptTitle;
  final String noteEmbedUrlPromptHint;
  final String noteEmbedUrlPromptConfirm;
  final String noteTableOfContentsEmpty;
  final String settingsPasscodeLockToggleLabel;
  final String settingsPasscodeLockDescription;
  final String settingsPasscodeBiometricToggleLabel;
  final String settingsPasscodeChangeButton;
  final String passcodeSetupTitle;
  final String passcodeSetupEnterPrompt;
  final String passcodeSetupConfirmPrompt;
  final String passcodeSetupMismatchError;
  final String passcodeSetupConfirmButton;
  final String passcodeCurrentPrompt;
  final String passcodeIncorrectError;
  final String passcodeLockScreenTitle;
  final String passcodeLockScreenBiometricButton;
  final String passcodeLockScreenForgotButton;
  final String Function(int seconds) passcodeLockoutMessageTemplate;
  final String passcodeForgotDialogTitle;
  final String passcodeForgotDialogMessage;
  final String passcodeForgotDialogConfirmButton;
  final String createGroupTitle;
  final String createGroupNameLabel;
  final String createGroupNameRequiredError;
  final String createGroupMultiRoomTitle;
  final String customEmojiInsertButton;
  final String createGroupMultiRoomSubtitle;
  final String createGroupNextButton;
  final String createGroupMemberStepTitle;
  final String createGroupSearchLabel;
  final String createGroupNoFriends;
  final String createGroupNoMatch;
  final String Function(Object error) createGroupFriendsLoadError;
  final String Function(int count) createGroupSelectedCount;
  final String genericErrorMessage;
  final String Function(Object error) genericErrorTemplate;
  final String notFoundSubtitle;
  final String notFoundBody;
  final String notFoundBackToTop;
  final String notFoundContact;
  final String Function(Object error) signInFailedTemplate;
  final String signInTagline;
  final String signInWithGoogleButton;
  final String signInWithAppleButton;
  final String Function(Object error) authGateErrorTemplate;
  final String rhingSeedSetupAppBarTitle;
  final String rhingSeedSetupIntro;
  final String rhingSeedSetupRules;
  final String rhingSeedSetupInvalidError;
  final String rhingSeedSetupTakenError;
  final String rhingSeedSetupAlreadyRegisteredError;
  final String Function(Object error) rhingSeedSetupFailedTemplate;
  final String rhingSeedSetupSubmitButton;
  final String residenceSurveyAppBarTitle;
  final String residenceSurveyIntro;
  final String residenceSurveyPrivacyNote;
  final String residenceSurveyLanguageLabel;
  final String residenceSurveySearchHint;
  final String residenceSurveyNoResults;
  final String residenceSurveyPrefectureLabel;
  final String residenceSurveyNotSelected;
  final String residenceSurveyOutsideJapan;
  final String residenceSurveySubmitButton;
  final String Function(Object error) residenceSurveySaveFailedTemplate;
  final String settingsUsageGuide;
  final String guideListIntro;
  final String guideListDebugNotice;
  final String settingsContact;
  final String guideArticleOpen;
  final String tutorialStop;
  final String tutorialNext;
  final String tutorialDoneTitle;
  final String tutorialDoneClose;
  final String Function(int step, int total) tutorialStepCounterTemplate;
  final String settingsResidence;
  final String termsConsentAppBarTitle;
  final String termsConsentIntro;
  final String termsConsentTermsLink;
  final String termsConsentPrivacyLink;
  final String termsConsentDisclaimerLink;
  final String termsConsentCheckbox;
  final String termsConsentContinueButton;
  final String Function(int days) accountSuspendedRemainingDaysTemplate;
  final String Function(int hours) accountSuspendedRemainingHoursTemplate;
  final String chatJumpNotFoundMessage;
  final String chatReturnToOriginalMessage;
  final String chatNoMessagesYet;
  final String Function(String time, String duration)
  callSummaryStartedAtTemplate;
  final String Function(int hours, int minutes)
  callDurationHoursMinutesTemplate;
  final String Function(int hours) callDurationHoursTemplate;
  final String Function(int minutes, int seconds)
  callDurationMinutesSecondsTemplate;
  final String Function(int minutes) callDurationMinutesTemplate;
  final String Function(int seconds) callDurationSecondsTemplate;

  /// 不在着信の記録の文言（2026-11-17）。
  final String callMissedLabel;
  final String callCancelledLabel;
  final String roomDefaultName;
  final String Function(String dmTerm) talksEmptyDmTemplate;
  final String Function(String plazaTerm) talksEmptyGroupTemplate;
  final String settingsHexColorFormatError;
  final String cameraNotFoundError;
  final String Function(Object error) cameraStartFailedTemplate;
  final String Function(Object error) cameraSwitchFailedTemplate;
  final String cameraRetakeButton;
  final String cameraSendButton;
  final String callStatusCalling;
  final String callStatusConnecting;
  final String callStatusActive;
  final String callStatusEnded;
  final String callCalleeBusy;
  final String urgentCallConfirmTitle;
  final String urgentCallConfirmBody;
  final String urgentCallConfirmAction;

  /// 通話中に、別の寄合の通話へ入る時の確認（2026-12-06）。
  final String switchCallConfirmTitle;
  final String switchCallConfirmBody;
  final String switchCallConfirmAction;
  final String settingsUrgentCallTitle;
  final String settingsUrgentCallDescription;
  final String settingsUrgentCallAllowed;
  final String settingsUrgentCallNotAllowed;
  final String settingsUrgentCallOpenSettings;
  final String callConnectionUnstableEllipsis;
  final String callConnectionUnstable;
  final String callEstablishing;
  final String callEstablishingSlow;
  final String callEstablishingGroup;
  final String callStatusEstablishing;
  final String callPeerConnecting;
  final String Function(int max) callFullMessageTemplate;

  /// 通話の着信バナーの「拒否」「応答（広場は参加）」ボタンの説明（2026-11-12）。
  final String callDeclineButton;
  final String callAnswerButton;
  final String groupCallWaitingForOthers;
  final String callReturnChip;
  final String workshopStandardCardHint;
  final String mediaSkipForwardLabel;
  final String mediaSkipBackwardLabel;
  final String mediaVideoUnplayableNotice;

  /// 通話中の広場の語らいを開いた時に出す、参加を促すバナー（2026-10-21）。
  final String Function(bool isVideo) groupCallInProgressBannerLabel;

  /// 通話に入っている人の呼び名の並べ方（バナー・一覧の標、2026-11-17）。2人・3人以上。
  final String Function(String a, String b) callPresenceNamesTwo;
  final String Function(String a, int others) callPresenceNamesMore;

  /// 通話中の語らいの標（寄合一覧・タブ）の文言。
  final String callPresenceChipLabel;

  /// 寄合の一覧が読み込めず空のまま止まった時の表示（2026-11-17）。
  final String roomsLoadFailed;
  final String roomsLoadRetry;

  /// 広場通話で1人を拡大表示している間の、一覧（グリッド）に戻るボタンの説明（2026-10-21）。
  final String callPinWindow;
  final String callUnpinWindow;
  final String groupProfileCardChangeImage;

  /// 誕生日（蔵で登録、仕立てでカード毎に表示を選ぶ、2026-10-23追加）。
  final String profileBirthdaySectionTitle;
  final String profileAddBirthday;
  final String birthdayYearLabel;
  final String birthdayMonthLabel;
  final String birthdayDayLabel;
  final String birthdayYearUnset;
  final String birthdayInvalidError;
  final String workshopBirthdayFieldLabel;
  final String workshopRhingSeedFieldLabel;
  final String workshopRhingSeedFieldShortLabel;
  final String settingsSeedSearchableTitle;
  final String settingsSeedSearchableDescription;
  final String switchAccountsSection;
  final String switchAccountsAdd;
  final String switchAccountsAddHint;
  final String switchAccountsCurrent;
  final String switchAccountsRemove;
  final String switchAccountsRemoveTitle;
  final String switchAccountsRemoveBody;
  final String switchAccountsTrustTitle;
  final String switchAccountsTrustBody;
  final String switchAccountsTrustConfirm;
  final String switchAccountsLimit;
  final String switchAccountsKiwamiBody;
  final String switchAccountsKiwamiLapsed;
  final String switchAccountsReloginNeeded;
  final String switchAccountsFailed;
  final String switchAccountsAdded;
  final String switchAccountsAddFailed;
  final String switchAccountsAddingBanner;
  final String switchAccountsSavedTitle;
  final String switchAccountsCancelAdd;
  final String switchAccountsLongPressHint;
  final String switchAccountsLogoutTitle;
  final String switchAccountsLogoutBody;
  final String switchAccountsLogout;
  final String switchAccountsSwitching;
  final String switchAccountsCallNotEntered;
  final String workshopBirthdayNotRegisteredHint;

  final String workshopFontLabel;

  /// ラベルの欄に入り切らない時に使う略称（2026-10-31）。
  final String workshopFontShortLabel;

  /// カード内の文字の色の編集（2026-10-31）。「自動」は色を指定しない状態
  /// （背景画像があれば白、無ければテーマの色）。
  final String workshopFontColorLabel;
  final String workshopFontColorShortLabel;

  static final ja = Strings._(
    navTalk: '語らい',
    navProfile: '身だしなみ',
    navSettings: '設定',
    navAccount: 'アカウント',
    yokochoInfoCount: '収録数',
    yokochoInfoCategory: 'カテゴリ',
    yokochoInfoPublished: '公開日',
    yokochoInfoTags: 'タグ',
    yokochoNoteUse: '入手すると、DaiDaiアプリでこのぺったんが使えるようになります。',
    yokochoNoImage: '画像が有りません',
    navYokocho: '横丁',
    yokochoSearchHint: 'ぺったんを検索',
    yokochoFilterAll: 'すべて',
    yokochoFilterOwned: '所持',
    yokochoFilterFavourites: 'お気に入り',
    yokochoFilterCart: 'カート',
    yokochoEmpty: 'ぺったんが有りません',
    yokochoFree: '無料',
    yokochoAcquire: '入手する',
    yokochoAcquired: '入手しました',
    yokochoAcquireFailed: '入手できませんでした',
    yokochoOwnedBadge: '所持中',
    yokochoAddFavourite: 'お気に入りに追加',
    yokochoRemoveFavourite: 'お気に入りから外す',
    yokochoAddCart: 'カートに入れる',
    yokochoRemoveCart: 'カートから出す',
    yokochoAcquireAllFree: 'カートの無料分を全て入手',
    yokochoEnding: 'まもなく公開を終了します',
    yokochoSignInNeeded: 'ログインすると使えます',
    addMenuDmTitleTemplate: (dmTerm) => '$dmTermを始める',
    addMenuDmSubtitle: '1対1で話す相手を追加する',
    addMenuGroupTitleTemplate: (plazaTerm) => '$plazaTermを作る',
    addMenuGroupSubtitle: '複数人のグループを作る（1人でも作れます）',
    talksSearchHint: '検索',
    talksSearchNoResults: '見つかりませんでした',
    talksSearchSectionMessages: 'メッセージ',
    talksSearchScreenTitle: '検索',
    settingsFolderAccount: 'アカウント',
    settingsFolderApplication: '使い心地',
    settingsFolderDesign: '色',
    settingsFolderLanguage: '言語',
    settingsFolderNotifications: '通知',
    settingsNotificationsEnableTitle: 'プッシュ通知',
    settingsNotificationsEnableSubtitle:
        'アプリを閉じていても新着メッセージを通知します（対応: Web・Android）',
    settingsNotificationsPermissionDeniedError:
        '通知の許可が得られませんでした。ブラウザ/OSの設定をご確認ください。',
    settingsNotificationsDeviceTitle: '他のアカウントの通知も受け取る',
    settingsNotificationsDeviceSubtitle:
        'オンの間は、この端末に保存しているアカウント全ての通知が届きます。オフにすると、今使っているアカウントの通知だけが届きます。別のアカウントに切り替えると、届くのも、そのアカウントの通知に切り替わります。他の端末には影響しません。',
    settingsFolderTalk: '語らい',
    settingsNavChipsTitle: 'メニューチップ',
    settingsNavChipsDescription:
        'メニューの並びと位置（揃え）を変えられます。\n縦表示は下部で左・中央・右、横表示は左端で上・中央・下に揃います。',
    settingsNavChipsAlignmentTitle: '揃え',
    settingsNavChipsAlignmentNarrowTitle: '縦表示の揃え',
    settingsNavChipsAlignmentWideTitle: '横表示の揃え',
    settingsNavChipsAlignmentSyncNote: 'この揃えは、設定・身だしなみの項目一覧の位置にも使われます。',
    settingsNavChipsAlignStart: '左揃え',
    settingsNavChipsAlignCenter: '中央揃え',
    settingsNavChipsAlignEnd: '右揃え',
    settingsNavChipsAlignTop: '上揃え',
    settingsCategoryListVerticalTitle: '設定・身だしなみの項目の上下の位置',
    settingsCategoryListHorizontalTitle: '設定・身だしなみの項目の左右の位置',
    settingsCategoryListVerticalWideTitle: '設定・身だしなみの項目の上下の位置',
    settingsCategoryListVerticalTop: '上',
    settingsCategoryListVerticalCenter: '中央',
    settingsCategoryListVerticalBottom: '下',
    settingsNavChipsAlignBottom: '下揃え',
    settingsNavChipsOrderTitle: '並び',
    settingsNavChipsAccountTitle: 'アカウントのタブを表示する',
    settingsNavChipsAccountSubtitle: '縦画面で、アカウントを2つ以上保存している時に出ます（この端末のみ）',
    settingsNavChipsYokochoTitle: '横丁のタブを表示する',
    settingsNavChipsYokochoSubtitle: 'ぺったんの閲覧・入手をアプリの中で行います（この端末のみ）',
    settingsCallJoinCameraTitle: 'ビデオ通話に参加する時カメラをオンにする',
    settingsCallJoinCameraSubtitle:
        'オフにすると、ビデオ通話に応答・参加した時はカメラを切った状態（音声のみ）で入ります。\n通話中にいつでもオンに出来ます。\n自分から発信する1対1のビデオ通話には影響しません。',
    settingsFolderSupport: '運営',
    settingsAnnouncements: 'お便り',
    settingsCommunity: 'Rhingコミュニティに参加',
    communityPromptBody: 'DaiDaiを使う仲間が集まる広場です。まずはここで、気軽に話してみませんか？',
    communityPromptLater: '今はしない',
    communityPromptJoin: '参加する',
    settingsAboutApp: 'アプリについて',
    settingsAppVersion: 'バージョン',
    settingsTermsOfService: '利用規約',
    settingsPrivacyPolicy: 'プライバシーポリシー',
    settingsDisclaimer: '免責事項',
    settingsOpenSourceLicenses: 'オープンソースライセンス',
    settingsBlockedUsersTitle: 'ブロックしたユーザー',
    settingsBlockedUsersEmpty: 'ブロックしたユーザーはいません',
    settingsBlockedUsersLoadFailed: '取得に失敗しました',
    settingsBlockedUsersUnblock: 'ブロック解除',
    settingsBlockedUsersShowMoreTemplate: (remaining) => 'もっと見る（あと$remaining件）',
    settingsAccentColor: 'アクセントカラー',
    settingsAccentColorGekigaHint: '劇画UIでは背景色として使われます',
    settingsAppearanceGekigaLockedHint: '劇画UIを選択中は変更出来ません',
    settingsAppearance: '背景',
    settingsAppearanceLight: '胡粉',
    settingsAppearanceDark: 'ダーク',
    settingsAppearanceSystem: '端末に合わせる',
    darkVariantSoft: '鈍色',
    darkVariantStandard: '墨色',
    darkVariantBlack: '漆黒',
    settingsColorCode: 'カラーコード',
    settingsColorPresets: 'プリセット',
    settingsTextColorTitle: 'フォントカラー',
    settingsTextColorDescription:
        '今の背景の文字色をカラーコードで指定出来ます。\n背景に近い色を選ぶと読みにくくなるため注意して下さい。',
    settingsTextColorGekigaDescription:
        'ブロックの外の文字の色を、カラーコードで指定出来ます。\n黒いブロックの上の文字は、白で固定です。',
    settingsTextColorLightLabel: '',
    settingsOnAccentColorLabel: 'アクセント上',
    settingsOnAccentColorAuto: '自動',
    settingsTextColorDarkLabel: '',
    settingsCustomColorRegister: 'この色を登録',
    settingsCustomColorLimitReachedTemplate: (max) => '登録上限（$max色）に達しています',
    settingsCustomColorDeleteConfirmTitle: 'この色を削除しますか？',
    settingsCustomColorDeleteConfirmButton: '削除する',
    settingsLogout: 'ログアウト',
    settingsDisplayLanguage: '言語',
    settingsTimeFormat: '時刻の表示方法',
    settingsTimeFormat24h: '24時間表記',
    settingsTimeFormat12h: '12時間表記',
    settingsSubUI: 'スタイル',
    settingsUIDescription: 'アプリ全体の見た目を選べます。',
    settingsUiStyleFlatLabel: 'フラット',
    settingsUiStyleGekigaLabel: '劇画',
    settingsUiStyleGlassLabel: 'ガラス',
    settingsUiStyleBlockLabel: '版画',
    settingsUiStyleChalkLabel: 'チョーク',
    settingsUiStyleKinariLabel: '紙肌',
    settingsUiStyleSlantLabel: '斜陽',
    settingsDesignPin: 'ピン留め',
    settingsDesignUnpin: 'ピン留めを外す',
    settingsThemePackFallbackTemplate: (reason) =>
        '意匠を読み込めなかった為、標準の版画に戻しました。$reason',
    settingsThemePackSuspendedNotice: '使っていた意匠の配信が停止された為、標準の版画に戻しました。',
    settingsThemePackUpdateAvailable: '新しい版が有ります',
    settingsCustomAppearanceInvalid: '6桁のカラーコードで入力してください。',
    settingsBackgroundPresetBoard: '黒板',
    settingsChatLayoutTitle: 'メッセージの表示',
    settingsChatLayoutSideBySide: '自分は右・相手は左',
    settingsChatLayoutSideBySideDescription:
        '自分のアイコンは表示しません。\n一対では相手のアイコン・呼び名も表示しません。\n'
        'この設定は自分の画面にのみ反映され、相手の語らいの表示には影響しません。',
    settingsChatLayoutAllLeft: 'どちらも左寄せ',
    settingsChatLayoutAllLeftDescription:
        '自分・相手ともにアイコンと呼び名を表示します。\n'
        'この設定は自分の画面にのみ反映され、相手の語らいの表示には影響しません。',
    settingsSlideTransitionTitle: '画面遷移',
    settingsSlideTransitionSlideBlur: 'スライド＋滲み',
    settingsSlideTransitionSlide: 'スライド',
    settingsSlideTransitionSuck: '吸い込み',
    settingsSlideTransitionPop: 'ポップ',
    settingsSlideTransitionDraw: '描き',
    settingsSlideTransitionSweep: '走り',
    settingsAnimationTitle: 'アニメーション',
    settingsAnimationDescription:
        'アイコンの回転や伸び縮みなどの動きを、使うかどうかを選びます。\n初期設定では、端末の設定に合わせます。一度切り替えると、以後はこの設定に従います。\n選択の動きと画面遷移は、それぞれの設定に従います。',
    settingsAnimationToggle: 'アニメーションを使う',
    chatAttachmentExpired: '保存期限が過ぎたため、この添付は削除されました',
    settingsTalksListLayoutTitle: '語らい一覧のレイアウト',
    settingsTalksListLayoutNote:
        '縦画面・横画面でそれぞれ別に保存されます。\n横画面のコンピューターでは、この設定にかかわらず左右分割で表示されます。',
    settingsTextSizeTitle: 'フォントサイズ',
    settingsTextSizeSubtitle:
        'アプリ全体の文字の大きさを変えます。\n「アイコン＋寄合一覧」の幅とアイコンも一緒に大きくなります。\nこの端末だけに保存されます。',
    settingsTextSizeExtraSmall: '特小',
    settingsTextSizeSmall: '小',
    settingsTextSizeMedium: '中',
    settingsTextSizeLarge: '大',
    settingsTextSizeExtraLarge: '特大',
    settingsIconSplitAdjustTitle: '幅を調整',
    settingsIconSplitAdjustButton: '幅を調整する',
    settingsIconSplitAdjustNote:
        '語らい一覧の幅は、区切り線を長押しするか、下のブロックを押すと、ドラッグして変えられます（ダブルタップで元の幅、もう一度長押しで終了）。\nこの端末だけに保存されます。',
    settingsBackgroundParticlesTitle: '背景の粒子',
    settingsBackgroundParticlesSubtitle:
        '背景に、粒子と線を表示します。マウスや指の近くで、線が伸びます。\nアカウントに保存され、他の端末にも反映されます。',
    settingsSlidePickTitle: '押したまま滑らせて選ぶ',
    settingsSlidePickSubtitle:
        'メニューチップや語らいのボタンを押したまま指を滑らせ、離した所を選びます。\nオフにすると、1回ずつタップして操作します。',
    settingsTabSwitchTransitionTitle: 'タブの切り替えに使う',
    settingsTabSwitchTransitionSubtitle:
        'オンにすると、メニューチップのタップや、なぞり・横スワイプによる切り替えも、上で選んだ動きで見せます。',
    settingsWaterMotionTitle: '選択の動き',
    settingsMotionLiquid: '液体',
    settingsMotionImpact: '衝撃',
    settingsMotionFlicker: '揺らぎ',
    settingsMotionNone: '無し',
    settingsMotionRing: '囲み',
    settingsMotionDraw: '描き',
    settingsMotionSlide: '滑り',
    settingsWaterMotionSubtitle:
        '選択の動きを選びます。\n「液体」: チップを1つずつ分けて、色が液体のように流れ込みます。\n「描き」: チップを1つずつ分けて、色がペンで塗られます。\n「囲み」: チップを1本の帯にまとめて、選択中を丸で囲みます。\n「なし」: チップを1つずつ分けて、その場で切り替わります。\n端末の「動きを減らす」設定には関係なく動きます。',
    settingsTalksListMirrorTitle: '左右を反転する',
    settingsTalksListMirrorSubtitle: '「アイコン＋寄合一覧」の時、アイコン列を右端に、メッセージ画面を左にします。',
    settingsRoomListSwipeTitle: '寄合一覧の横スワイプ',
    settingsRoomListSwipeNote:
        'スマホの縦表示で「アイコン＋寄合一覧」の寄合一覧を横にスワイプした時の動きです。この端末だけに保存します。',
    settingsRoomListSwipeOpenTitle: 'メッセージ画面を開く',
    settingsRoomListSwipeOpenDescription:
        '左へスワイプすると、選択中の寄合のメッセージ画面を開きます。先に右へスワイプすると、隣のタブへ切り替わります。',
    settingsRoomListSwipeTabTitle: 'メニューのタブを切り替える',
    settingsRoomListSwipeTabDescription:
        '左右どちらへスワイプしても、隣のタブへ切り替わります。メッセージ画面は寄合をタップして開きます。',
    settingsTalksListLayoutStandard: 'アイコンのみ',
    settingsTalksListLayoutStandardDescription: '一対・広場をアイコンで縦一列に表示します。',
    settingsTalksListLayoutIconSplit: 'アイコン＋寄合一覧',
    settingsTalksListLayoutIconSplitDescription:
        '左にアイコン一覧、右に選んだ語らいの寄合一覧を表示します。',
    settingsFontDesign: 'フォントデザイン',
    fontDesignHannariMinchoLabel: 'はんなり明朝',
    fontDesignKagurazakaLabel: '神楽坂',
    fontDesignKiwiMaruLabel: 'キウイ丸',
    fontDesignShipporiMinchoLabel: 'しっぽり明朝',
    fontDesignNotoSansJpLabel: 'Noto Sans JP',
    fontDesignNotoSerifJpLabel: 'Noto Serif JP',
    fontDesignGenShinGothicLabel: '源真ゴシック',
    fontDesignGenJyuuGothicLabel: '源柔ゴシック',
    fontDesignRoundedMPlusLabel: '自家製 Rounded M+',
    fontDesignGochikakutto851Label: '851ゴチカクット',
    fontDesignMakinas4FlatLabel: 'マキナス',
    fontDesignKurobaraCinderellaLabel: '黒薔薇シンデレラ',
    fontDesignPigmo01Label: 'ピグモ01',
    fontDesignKeifontLabel: 'けいふぉんと！',
    fontDesignPopRumCuteLabel: 'ポプらむ☆キュート',
    fontDesignZenKakuGothicNewLabel: 'Zen角ゴシック New',
    fontDesignZenOldMinchoLabel: 'Zenオールド明朝',
    fontDesignZenMaruGothicLabel: 'Zen丸ゴシック',
    fontDesignKleeOneLabel: 'Klee One',
    fontDesignYomogiLabel: 'よもぎ',
    fontDesignKaiseiDecolLabel: 'Kaisei Decol',
    fontDesignBizUdpMinchoLabel: 'BIZ UDPMincho',
    fontDesignBizUdGothicLabel: 'BIZ UDGothic',
    fontDesignChikaraDzuyoku851Label: '851チカラヅヨク',
    fontDesignChikaraYowaku851Label: '851チカラヨワク',
    fontDesignKiwamiExclusiveNotice: '極み限定',
    kiwamiOnlyTitle: '極み限定の機能です',
    kiwamiOnlyFontBody: 'このフォントは、有料プラン「極み」で使えます。',
    kiwamiOnlyReadReceiptsBody: '既読を隠す機能は、有料プラン「極み」で使えます。',
    kiwamiOnlyClose: '閉じる',
    kiwamiUnavailableOnStore: 'この機能は、このアプリでは使えません。',
    kiwamiOnlyProfileLimitBody:
        '極みでは、プロフィールカードを10枚まで作れ、蔵のSNSのURLは7件まで、カード1枚に載せるURLは5件まで使えます。',
    workshopMoreWithKiwami: '極みでカードをもっと作る（最大10枚）',
    workshopMoveEarlier: '前へ動かす',
    calendarGoogleNotSynced: '回答を保存しました。Googleカレンダーにはまだ反映していません',
    calendarGoogleSyncNow: '反映する',
    sharePreparing: '共有の準備中',
    groupRoomNotificationsLabel: '通知',
    groupRoomReadReceiptsLabel: '既読',
    workshopMoveLater: '後ろへ動かす',
    kiwamiPurchase: '極みを購入する',
    kiwamiSectionTitle: 'サブスク',
    kiwamiManage: '契約の管理（解約・カードの変更）',
    kiwamiManageTitle: '契約の管理',
    kiwamiManageExplain:
        '解約は、ここで行えます。カードの変更と、解約の取り消しは、決済サービスStripeの管理画面で行います。下のボタンを押すと、別のタブで開きます。',
    kiwamiManageOpenButton: '管理画面を開く',
    kiwamiCancelButton: '解約する',
    kiwamiCancelConfirmTitle: '解約しますか？',
    kiwamiCancelConfirmBody: '支払い済みの期間の終わりまでは、今のまま使えます。その後は、更新されません。',
    kiwamiCancelConfirmAction: '解約する',
    kiwamiCancelDone: '解約しました',
    kiwamiCancelFailed: '解約できませんでした。時間をおいて、もう一度お試しください。',
    kiwamiStatusChecking: '契約の状態を確認しています',
    kiwamiStatusUnavailable: '契約の状態を取得できませんでした',
    kiwamiStatusNone: 'Stripeの契約は見つかりません。ここからは管理できません。',
    kiwamiStatusGranted: '契約中です。購入ではなく、運営が付与したので、ここからは管理できません。',
    kiwamiStatusActive: (date) => '契約中です。次回の更新は$dateです。',
    kiwamiStatusCancelScheduled: (date) => '解約済みです。$dateまでは、今のまま使えます。',
    kiwamiStatusPastDue: '契約中ですが、支払いが遅れています。カードを確認してください。',
    kiwamiStatusEnded: '契約は終了しています。',
    kiwamiManageFailed: '契約が見つかりませんでした。購入していない場合や、運営が付与した場合は、ここからは管理出来ません。',
    kiwamiManageUnavailable: '契約の管理を開けませんでした。しばらくしてからもう一度お試しください。',
    fontDesignShowMoreTemplate: (remaining) => 'もっと見る（あと$remaining件）',
    fontDesignSameAsSystemLabel: 'システムと同じ',
    profileFontDesignSectionTitle: 'フォントデザイン',
    profileAddFontDesign: 'フォントデザインを追加',
    profileFontDesignDialogTitle: 'フォントデザインを追加',
    profileFontDesignDialogEditTitle: 'フォントデザインを編集',
    settingsSubSound: 'サウンド',
    settingsSoundRingtoneTitle: '着信音',
    settingsSubCallDisplay: '通話',
    settingsCallMiniTitle: '通話画面を出た時のミニ表示',
    settingsCallMiniVideoLabel: '映像つきの小窓',
    settingsCallMiniBarLabel: 'チップ',
    settingsCallMiniNoneLabel: '何も出さない',
    settingsCallMiniNoneHint:
        'この端末だけの設定です。「何も出さない」にした時は、通話中の寄合の標（電話のアイコン）をタップすると通話画面へ戻れます（スマホは通知からも戻れます）',
    settingsCallPipTitle: 'アプリを離れた時のピクチャーインピクチャー（Android）',
    settingsCallPipVideoLabel: '映像・画面共有がある時だけ',
    settingsCallPipAlwaysLabel: '常に出す',
    settingsCallPipNeverLabel: '出さない',
    settingsCallPipHint:
        'ピクチャーインピクチャーは、アプリから一度ホームに戻ってからでないと出ません。最近のアプリ画面から別のアプリへ直接移る時は、Androidの制約で出ません',
    settingsRingtoneEnabledTitle: '着信音を鳴らす',
    settingsRingEnabledSubtitle:
        'この端末だけの設定です。オフにすると、音が出ません（Androidの着信通知は振動も止まります）',
    settingsSoundNotificationTitle: '通知音',
    soundPresetRetroLabel: 'レトロ',
    soundPresetMarimbaLabel: 'マリンバ',
    soundPresetClassicLabel: 'クラシック',
    soundPresetFutureLabel: 'フューチャー',
    soundPresetChimeLabel: 'チャイム',
    soundPresetPopLabel: 'ポップ',
    soundPresetHappyLabel: 'ハッピー',
    soundUploadOptionLabel: 'アップロード',
    soundUploadTooLargeError: 'ファイルサイズが大きすぎます（5MB以下にして下さい）',
    soundUploadUnsupportedFormatError:
        '対応していない形式です（mp3・wav・m4a・ogg・aacのいずれかを選んで下さい）',
    settingsAccountInfoSection: 'アカウント情報',
    settingsRhingSeedLabel: 'Rhing Seed',
    settingsRhingSeedChange: 'Rhing Seedを変更',
    rhingSeedChangeNotice:
        'Rhing Seedは100日に1回だけ変更できます。変更前のRhing Seedは60日間、他の人が使えません。その間、変更前のRhing Seedで配った招待リンク・QRコードは新しいRhing Seedへ転送されます（ログインには新しいRhing Seedを使います）。',
    rhingSeedChangeNewLabel: '新しいRhing Seed',
    rhingSeedChangeSubmit: '変更する',
    rhingSeedChangeSameError: '現在のRhing Seedと同じです',
    rhingSeedChangeTooSoonTemplate: (date) => '$date以降に変更できます',
    rhingSeedChangeFailedTemplate: (error) => '変更に失敗しました: $error',
    rhingSeedChangeDone: 'Rhing Seedを変更しました',
    settingsSecurity: 'セキュリティ',
    settingsTwoFactor: '2段階認証',
    twoFactorEnabledStatus: '有効',
    twoFactorDisabledStatus: '無効',
    twoFactorSetupDialogTitle: '2段階認証を設定',
    twoFactorSetupDescription:
        '認証アプリ（Google Authenticator等）でQRコードを読み取るか、シークレットキーを手入力してから、表示された6桁のコードを入力して下さい。',
    twoFactorSecretKeyLabel: 'シークレットキー',
    twoFactorCodeLabel: 'コード',
    twoFactorEnrollButton: '有効にする',
    twoFactorInvalidCodeError: 'コードが正しくありません',
    twoFactorDisableConfirmTitle: '2段階認証を無効にしますか？',
    twoFactorDisableConfirmMessage: '次回以降のログインでコードの入力を求められなくなります。',
    twoFactorDisableConfirmButton: '無効にする',
    twoFactorRequiresRecentLoginError: '確認の為、もう一度ログインしてからお試しください。',
    twoFactorReauthenticateButton: '再ログインする',
    twoFactorChallengeTitle: '認証アプリのコードを入力',
    twoFactorChallengeDescription: 'アプリに表示されているコードを入力して下さい。',
    twoFactorChallengeConfirmButton: '確認',
    qrLoginDialogTitle: 'QRコードでログイン',
    qrLoginDialogDescription:
        'ログイン済みの端末でDaiDaiを開き、設定＞アカウント＞QRコードでログイン＞「QRコードを読み取る」から、このQRコードを読み取って下さい。ログイン済みの端末のQRコードを、下のボタンから読み取ることもできます。',
    qrLoginComputerDescription:
        'ログイン済みのスマホやタブレットでDaiDaiを開き、設定＞アカウント＞QRコードでログイン＞「QRコードを読み取る」から、このQRコードを読み取って下さい。',
    qrLoginExpiredMessage: 'QRコードの有効期限が切れました',
    qrLoginRefreshButton: '更新する',
    qrLoginSignInError: 'ログインに失敗しました',
    passkeyCreateAccountButton: 'パスキーで新しく始める',
    passkeyCreateAccountNote:
        'Google・Appleのアカウントは使いません。パスキーを、この端末かパスワードマネージャーに保存します。保存の提案を断ると、セキュリティキーを求められることがあります。',
    passkeyCreateWarningTitle: 'パスキーを失うと入れなくなります',
    passkeyCreateWarningBody:
        'このアカウントには、パスキーでだけ入れます。パスキーを失うと、復旧する方法はありません（DaiDaiは、メールアドレスも電話番号も持たないためです）。複数の端末にパスキーを登録しておくことをおすすめします。すべて失った場合、アカウントは諦めていただくことになります。',
    passkeyCreateWarningCheckbox: 'パスキーを失うと入れなくなることを理解しました',
    passkeyCreateWarningContinue: '続ける',
    passkeyManagementSingleCredentialNote:
        'パスキーが1つだけです。失うと、このアカウントには入れなくなります。別の端末にも登録しておくことをおすすめします。',
    passkeyCreateFailed: 'パスキーを作れませんでした。もう一度お試しください。',
    passkeySignInButton: 'パスキーでログイン',
    passkeySignInDialogDescription:
        '登録済みのRhing Seedを入力して下さい。空欄のまま「ログイン」を押すと、保存済みのパスキーから選べます。',
    passkeySignInDialogRhingSeedLabel: 'Rhing Seed（空欄でもOK）',
    passkeySignInDialogSubmitButton: 'ログイン',
    passkeySignInDialogError: 'ログインに失敗しました。Rhing Seed又はパスキーをご確認ください。',
    loginLockedMessage: (minutes) =>
        'ログインの失敗が続いた為、一時的に止めています。あと$minutes分ほど待ってから、やり直してください。',
    passkeySignInDialogErrorNotFound: 'そのRhing Seedのアカウントが見つかりません。',
    passkeySignInDialogErrorNoPasskey:
        'このアカウントにはパスキーが登録されていません。Googleでログイン後、設定＞セキュリティからパスキーを追加出来ます。',
    qrLoginScanConfirmTitle: 'この端末でのログインを許可しますか？',
    qrLoginScanConfirmMessage: '心当たりが無い場合は許可しないで下さい。',
    qrLoginScanConfirmButton: '許可する',
    qrLoginInvalidQrError: '無効なQRコードです',
    qrLoginApproveError: '承認に失敗しました。QRコードの有効期限が切れている可能性があります。',
    qrLoginScanInstructionMessage:
        '別の端末のサインイン画面で「QRコードでログイン」を開き、表示されたQRコードをこの端末で読み取ります。',
    qrLoginScanInstructionButton: 'スキャンを開始する',
    qrLoginScanButton: 'QRコードを読み取る',
    qrIssueDialogTitle: 'QRコードでログイン',
    qrIssueDialogDescription:
        'ログインしたい端末でDaiDaiのログイン画面を開き、「QRコードを読み取ってログイン」からこのQRコードを読み取ってもらって下さい。',
    qrIssueExpiresHint: 'このQRコードは2分間有効で、1回だけ使えます。他の人には見せないで下さい。',
    qrIssueRequestTitle: 'ログインを許可しますか？',
    qrIssueRequestMessage: '別の端末がこのアカウントでログインしようとしています。心当たりがなければ拒否して下さい。',
    qrIssueAllow: '許可する',
    qrIssueDeny: '拒否する',
    qrIssueApproved: 'ログインを許可しました',
    qrIssueError: 'QRコードを作成出来ませんでした',
    qrScanLoginButton: 'QRコードを読み取ってログイン',
    qrScanLoginInstructionMessage:
        'ログイン済みの端末でDaiDaiを開き、設定＞アカウント＞セキュリティ＞「QRコードでログイン」を開いてQRコードを表示してから、この端末で読み取って下さい。',
    qrScanLoginWaitingTitle: 'ログインの許可を待っています',
    qrScanLoginWaitingMessage: 'ログイン済みの端末で「許可する」を押して下さい。',
    qrScanLoginDenied: 'ログインが許可されませんでした',
    qrScanLoginRequestError: 'このQRコードではログイン出来ません（期限切れ・使用済みの可能性があります）',
    settingsPasskey: 'パスキー',
    passkeyManagementListTitle: '登録済みのパスキー',
    passkeyManagementEmptyMessage: '登録済みのパスキーは有りません。',
    passkeyManagementAddButton: '＋ 新しいパスキーを追加',
    passkeyManagementDeleteConfirmTitle: 'このパスキーを削除しますか？',
    passkeyManagementDeleteConfirmMessage: '削除すると、この端末ではパスキーでログインできなくなります。',
    passkeyManagementDeleteConfirmButton: 'はい',
    passkeyManagementLastCredentialWarning:
        '最後のパスキーです。削除すると、このアカウントには入れなくなります（復旧する方法はありません）。',
    passkeyManagementAddError: 'パスキーの追加に失敗しました。',
    passkeyManagementDeleteError: 'パスキーの削除に失敗しました。',
    passkeyManagementRenameError: 'パスキーの名前の変更に失敗しました。',
    passkeyManagementNameDialogTitle: 'パスキーの名前',
    passkeyManagementNameDialogHint: '例: MacBookのパスキー（空欄でも可）',
    passkeyManagementRenameTooltip: '名前を変更',
    settingsQrLogin: 'QRコードでログイン',
    settingsDeleteAccount: 'アカウントを削除',
    settingsSendKeyTitle: 'メッセージの送信キー',
    settingsSendKeyEnterToSend: 'Enterで送信、Shift+Enterで改行',
    settingsSendKeyCtrlEnterToSend: 'Enterで改行、Ctrl+Enterで送信',
    settingsSendKeySilentEnterToSend: 'Ctrl+Enterで相手に通知せず送信',
    settingsSendKeySilentCtrlEnterToSend: 'Ctrl+Shift+Enterで相手に通知せず送信',
    settingsAdvancedSectionTitle: '詳細設定',
    settingsGroupLook: '見た目',
    settingsGroupMotion: '動き',
    settingsGroupOperation: '操作',
    settingsGroupLanguageTime: '言語と時刻',
    settingsStickerSendModeTitle: 'ぺったんの送信方式',
    settingsStickerSendModeLine: '2回タップで送信',
    settingsStickerSendModeLineSubtitle: '1回目のタップで拡大表示、同じぺったんをもう一度タップすると送信します',
    settingsStickerSendModeDiscord: '1回タップで送信',
    settingsStickerSendModeDiscordSubtitle: 'タップすると即座に送信します',
    settingsDraftSyncTitle: '入力中のメッセージを他の端末と同期',
    settingsDraftSyncSubtitle: '入力欄に途中まで書いた内容を、別の端末で同じ語らいを開いた時に復元します',
    downloadSavedToPhotos: '写真に保存しました',
    downloadSavedToFolder: 'ダウンロードフォルダに保存しました',
    downloadFailed: 'ダウンロードできませんでした',
    settingsSuccessBannerTitle: '成功のお知らせを表示する',
    settingsSuccessBannerSubtitle:
        '転送やコピーなどが済んだ時の通知を、画面の上に出します。失敗の通知は常に出ます。この端末だけの設定です',
    settingsChatNameLineTitle: 'メッセージ画面の上に名前とメンバーを表示',
    settingsChatNameLineSubtitle:
        '寄合・お触れ・談論の名前と、人数・メンバーのアイコンを、メッセージ画面の上に出します。この端末だけの設定です',
    back: '戻る',
    friendSearchTitle: '友達を追加',
    friendSearchHint: '相手のRhing Seedを入力して友達申請を送ります。承認されると会話出来るようになります。',
    friendSearchLabel: '相手のRhing Seed',
    friendSearchButton: '申請を送る',
    friendSearchSearchButton: '検索',
    friendSearchNotFound: 'そのRhing Seedの住人は見つかりませんでした',
    friendSearchSelf: '自分自身には申請出来ません',
    friendRequestSent: '友達申請を送りました',
    friendRequestAlreadySent: '既に申請中です',
    friendRequestAlreadyFriends: '既に友達です',
    friendRequestAccept: '承認',
    friendRequestDecline: '拒否',
    userProfileCardSendRequest: '友達申請を送る',
    userProfileCardAcceptRequest: '友達申請を承認する',
    userProfileCardRequestPending: '申請中です。相手の承認をお待ちください',
    userProfileCardComposerHint: 'メッセージを添えて友達申請',
    userProfileCardComposerOptionalNote: '任意',
    userProfileCardComposerLimitNote: '100文字以内',
    userProfileCardComposerLockedHint: '友達申請を送信済みです。相手が承認するまで送れません',
    userProfileCardAcceptNotice: '送信すると友達申請を承認したことになります',
    friendRequestIncomingSubtitle: '相手から申請が届いています',
    friendRequestOutgoingSubtitle: '相手の承認を待っています',
    friendRequestRespondFailed: '処理できませんでした。もう一度お試しください',
    friendRequestMessageLabel: 'メッセージ（任意、100文字まで）',
    friendRequestRateLimited: '短時間に多くの友達申請を送っている為、しばらく時間をおいてから再度お試しください',
    accountSuspendedAutoUntilTemplate: (remaining) => '$remainingで自動的に解除されます',
    conversationPin: 'ピン留め',
    conversationUnpin: 'ピン留めを外す',
    conversationMute: '通知オフ',
    conversationUnmute: '通知オン',
    conversationBlock: 'ブロック',
    conversationBlockHint: 'この相手のメッセージ・通知・着信・友達申請を受け取りません。相手には分かりません',
    conversationUnblock: 'ブロック解除',
    contactAliasAction: '呼び名を指定',
    contactAliasTitle: '呼び名を指定',
    contactAliasHint: '自分だけに見える呼び名',
    contactAliasDescription: '相手には見えません。空にして保存するか、取り消すと、相手の呼び名に戻ります。',
    contactAliasClear: '取り消す',
    contactAliasOriginalTemplate: (name) => '元の呼び名: $name',
    conversationSortRecent: '最近会話した順',
    conversationSortKana: '五十音順',
    conversationSortUnreadFirst: '未読優先',
    conversationBlockedCannotSend: 'ブロック中のため送信出来ません',
    talksListPreviewImage: '[画像]',
    talksListPreviewMulti: '[複数の添付]',
    talksListPreviewVideo: '[動画]',
    talksListPreviewFile: '[ファイル]',
    conversationReadReceiptsDisable: '既読オフ',
    conversationReadReceiptsEnable: '既読オン',
    conversationReadReceiptsDisableConfirmTitle: '既読機能をオフにしますか？',
    conversationReadReceiptsDisableConfirmMessage: 'オフにすると今までの既読履歴が全て消えます。',
    conversationReadReceiptsDisableConfirmButton: 'はい',
    conversationReadReceiptsProposeDisable: '既読オフを提案',
    conversationReadReceiptsProposeEnable: '既読オンを提案する',
    conversationReadReceiptsBannerWaitingOff: '既読機能オフの提案の承認待ちです',
    conversationReadReceiptsBannerWaitingOn: '既読機能オンの提案の承認待ちです',
    conversationReadReceiptsBannerProposedOff: (senderLabel) =>
        '$senderLabelによって既読機能オフに関する操作が行われました。許可しますか？',
    conversationReadReceiptsBannerProposedOn: (senderLabel) =>
        '$senderLabelによって既読機能オンに関する操作が行われました。許可しますか？',
    conversationReadReceiptsBannerAcceptButton: '許可する',
    conversationReadReceiptsBannerDeclineButton: '許可しない',
    conversationReadReceiptsBannerCancelButton: '取り消す',
    conversationProposeSeverance: '絶縁を提案',
    severanceProposeDialogTitle: '絶縁を提案しますか？',
    severanceProposeDialogMessage:
        '相手が同意すると、これまでの会話履歴が完全に削除され、友達関係も解消されます。相手が同意するまでは何も起こりません。',
    severanceProposeButton: 'はい',
    severanceAcceptDialogTitle: '絶縁に同意しますか？',
    severanceAcceptDialogMessage:
        '同意すると、これまでの会話履歴が完全に削除され、友達関係も解消されます。この操作は取り消せません。',
    severanceAcceptButton: '同意して削除する',
    severanceBannerWaitingForOther: '絶縁を提案しました。相手の承認を待って下さい。',
    severanceBannerCancelButton: '取り消す',
    severanceBannerProposedByOther: '相手が絶縁を提案しています',
    severanceBannerDeclineButton: '今は同意しない',
    severanceBannerDeclinedByOther: '相手が絶縁を拒否しました',
    severanceBannerDeclinedOkButton: 'OK',
    severanceBannerAcceptButton: '同意する',
    readReceiptPopupTitle: '既読',
    reactionListPopupTitle: 'リアクション',
    chatSelectionModeTitle: (count) => '$count件選択中',
    chatDeleteConfirmTitle: 'メッセージを削除しますか？',
    chatDeleteConfirmMessage:
        '選択したメッセージがあなたのアカウントから見えなくなります（相手には引き続き見えます）。全員が同じメッセージを削除すると、サーバーからも完全に削除されます。この操作は取り消せません。',
    chatDeleteConfirmButton: '削除',
    chatReplyAction: '返信',
    chatEditAction: '編集',
    chatUnsendAction: '送信取り消し',
    chatReactAction: 'リアクション',
    chatCopyAction: 'コピー',
    chatPartialCopyAction: '部分コピー',
    chatSelectAction: 'メッセージを削除',
    chatPinAction: 'ピン留め',
    reportAction: '通報',
    reportUserAction: 'この住人を通報',
    reportGroupAction: 'この広場を通報',
    reportTitleMessage: 'メッセージを通報',
    reportTitleUser: '住人を通報',
    reportTitleGroup: '広場を通報',
    reportIntro: '通報は運営だけが確認します。相手には知らされません。',
    reportReasonLabel: '理由',
    reportReasonHarassment: '嫌がらせ・誹謗中傷',
    reportReasonSpam: 'スパム・宣伝',
    reportReasonSexual: '性的な内容',
    reportReasonChildSafety: '子どもの安全に関わる内容',
    reportReasonViolence: '暴力・自傷をあおる内容',
    reportReasonIllegal: '違法な内容',
    reportReasonImpersonation: 'なりすまし',
    reportReasonOther: 'その他',
    reportNoteHint: '補足（任意）',
    reportSubmit: '通報する',
    reportSentTitle: '通報を受け付けました',
    reportSentBody: '運営が内容を確認します。ご協力ありがとうございます。',
    reportAlreadySentBody: 'この通報は、既に受け付けています。運営が確認します。',
    reportFailed: '通報を送れませんでした。時間をおいて、もう一度お試しください。',
    reportTooMany: '通報の回数が多すぎます。しばらくしてから、もう一度お試しください。',
    reportClose: '閉じる',
    chatUnpinAction: 'ピン留め解除',
    chatPinnedMessagesTooltip: 'ピン留め',
    chatPinnedMessagesEmpty: 'ピン留めされたメッセージは有りません',
    chatSummaryAction: '要約',
    chatSummarySelectionModeTitle: (count) => '$count件を要約',
    chatSummaryCardTitle: 'AIによる要約',
    chatSummaryLoading: '要約しています',
    chatSummaryNoText: '要約できる本文がありません',
    chatSummaryTooLarge: '範囲が長すぎます。100件、8,000文字までにしてください',
    chatSummaryRateLimited: '要約の回数制限に達しました。時間を置いて試してください',
    chatSummaryTimeout: '要約が時間切れになりました',
    chatSummaryFailed: '要約できませんでした',
    chatScreenshotAction: 'スクリーンショット',
    chatScreenshotSelectionModeTitle: (count) => '$count件を撮影',
    chatScreenshotDialogTitle: 'スクリーンショットを撮影',
    chatScreenshotBlurCheckboxLabel: '呼び名にぼかしを入れる',
    chatScreenshotConfirmButton: '撮影する',
    chatScreenshotErrorMessage: 'スクリーンショットの作成に失敗しました',
    chatScreenshotSplitMessage: (count) => '選択範囲が長い為、画像を$count枚に分割しました',
    chatScreenshotSavedMessage: (count, path) =>
        '$count枚のスクリーンショットを保存しました: $path',
    chatScreenshotSavedToGalleryMessage: (count) =>
        '$count枚のスクリーンショットを写真に保存しました',
    chatScreenshotOpenFolderAction: 'ディレクトリを開く',
    chatScreenshotPhotoPermissionDeniedMessage:
        '写真への保存が許可されていません。OSの設定をご確認ください。',
    chatEditedLabel: '編集済み',
    chatInputHint: 'メッセージを入力...',
    announcementContactFormLabel: '質問・要望',
    chatReplyingToLabel: (senderLabel) => '$senderLabelへの返信',
    workshopDeleteCardTitle: (cardName) =>
        cardName.isEmpty ? 'このカードを削除しますか？' : '「$cardName」を削除しますか？',
    workshopDeleteCardBody: '削除したカードは元に戻せません。',
    workshopDeleteCardButton: 'このカードを削除',
    workshopReorderTooltip: 'ドラッグして並べ替え',
    workshopFocalDone: '完了',
    workshopFocalReset: 'リセット',
    workshopFocalBackgroundAdjust: '背景の位置を調整',
    workshopFocalIconAdjust: 'アイコンの位置を調整',
    workshopFocalCancel: 'キャンセル',
    workshopIconBackground: 'アイコンの背景色',
    workshopIconBackgroundTransparent: '透明',
    workshopIconBackgroundCustom: '色を指定',
    workshopLayoutLabel: '配置',
    workshopLayoutBottomLeft: '左下',
    workshopLayoutBottomCenter: '中央下',
    workshopLayoutTopLeft: '左上',
    workshopLayoutTopRight: '右上',
    workshopLayoutCenter: '中央',
    workshopLayoutBottomRight: '右下',
    workshopAlignLabel: '揃え',
    workshopAlignStart: '左',
    workshopAlignCenter: '中央',
    workshopAlignEnd: '右',
    mentionSectionMembers: 'メンバー',
    mentionSectionRoles: 'ロール',
    mentionEveryoneDescription: (plaza) => 'この$plazaの全員へ通知します。',
    chatEditingLabel: 'メッセージを編集中',
    chatUnsendConfirmTitle: '送信を取り消しますか？',
    chatUnsendConfirmMessage:
        'このメッセージは相手の画面からも完全に削除されます。既読・リアクション等も含めて痕跡は残りません。この操作は取り消せません。',
    chatUnsendConfirmButton: '取り消す',
    chatAttachFile: 'ファイル',
    chatAttachImage: '画像',
    chatAttachVideo: '動画',
    chatAttachCapture: '撮影',
    chatAttachPoll: '投票',
    chatNoStickersMessage: 'まだぺったんが有りません',
    stickerPackNotFoundMessage: 'このぺったんは見つかりませんでした',
    stickerSearchHint: 'ぺったんを検索',
    stickerRecentTab: '最近使ったぺったん',
    settingsStickersSection: 'ぺったんと意匠',
    settingsManageOwnedStickers: 'ぺったんと意匠を管理',
    settingsYokochoChipHidden: 'メニューチップの「横丁」を表示してください。',
    stickerNotOwnedMessage: 'このぺったんは所持していません',
    chatAttachmentTooLargeMessage: '2GBを超えるファイルは送信出来ません',
    chatAttachmentTooManyMessage: (max) => '一度に送れるのは$max件までです。先頭の$max件を送ります',
    chatPendingTrayLimitMessage: (max) => '一度に添付出来るのは$max件までです',
    chatPendingTrayRemoveTooltip: '外す',
    chatPendingTraySelectedCount: (count) => '$count件を選択中',
    chatPendingTrayDeleteSelected: '削除',
    chatPendingTrayClearSelection: '選択を解除',
    chatPendingTraySelectLabel: '選択',
    chatAttachmentBlockedExtensionMessage: 'この拡張子のファイルは送信出来ません',
    chatAttachmentSendFailedMessage: '送信に失敗しました',
    chatResendAction: '再送',
    chatAttachmentUploadingLabel: (percent) => 'アップロード中… $percent%',
    downloadConfirmTitle: 'ダウンロードしますか？',
    downloadConfirmMessage: (fileName) => '「$fileName」をダウンロードします。',
    downloadConfirmButton: 'ダウンロード',
    pdfOpenFailed: 'PDFを開けませんでした',
    mediaForwardTooltip: '転送',
    mediaShareTooltip: '共有',
    forwardDialogTitle: '転送先を選ぶ',
    forwardSearchHint: '検索',
    forwardPreviewTitle: '転送する内容',
    forwardChooseHint: '左から転送先を選んでください',
    forwardConfirm: '転送',
    forwardNoResults: '該当する転送先が有りません',
    forwardRecent: '最近',
    forwardBack: '戻る',
    forwardSending: '転送しています…',
    forwardDone: '転送しました',
    forwardFailed: '転送出来ませんでした',
    pdfPageCount: (count) => '$countページ',
    pdfDownloadAction: 'ダウンロードして開く',
    cancel: 'キャンセル',
    add: '追加',
    save: '保存',
    done: '完了',
    delete: '削除',
    showLess: '折りたたむ',
    profileIconSection: 'アイコン',
    profileBackgroundSection: '背景',
    profileNicknameHint: (term) => '友達には、Rhing Seedの代わりにここで選んだ$termが表示されます。',
    profileAddNickname: (term) => '$termを追加',
    profileAddStatusMessage: (term) => '$termを追加',
    profileNicknameDialogTitle: (term) => '$termを追加',
    profileNicknameDialogEditTitle: (term) => '$termを編集',
    profileNicknameDialogHint: (term) => '友達に表示する$termを入力',
    profileStatusMessageDialogTitle: (term) => '$termを追加',
    profileStatusMessageDialogEditTitle: (term) => '$termを編集',
    profileStatusMessageDialogHint: (term) => '$termを入力',
    profileSnsLinkSectionTitle: 'SNSのURL',
    profileAddSnsLink: 'URLを追加',
    profileSnsLinkDialogTitle: 'URLを追加',
    profileSnsLinkDialogEditTitle: 'URLを編集',
    profileSnsLinkDialogHint: 'https://...',
    profileSnsLinkInvalidError: 'URLの形式が正しくありません',
    workshopSnsLinkFieldLabel: 'URL',
    profileSaveError: '保存に失敗しました',
    profileIconUploadError: 'アイコンのアップロードに失敗しました',
    profileBackgroundUploadError: '背景のアップロードに失敗しました',
    workshopCardNameLabel: 'カード名（自分用のラベル）',
    workshopCardDialogTitleNew: 'プロフィールカードを作る',
    workshopCardDialogTitleEdit: 'プロフィールカードを編集',
    workshopFieldIcon: 'アイコン',
    workshopFieldBackground: '背景',
    workshopChoiceNone: 'なし',
    workshopFontChoiceSystem: 'システム',
    workshopChoiceSelected: '選択中',
    workshopChoiceSelect: '選ぶ',
    workshopEmptyMaterialHint: '蔵に素材が登録されていません',
    fieldRequiredError: '入力して下さい',
    enmusubiInviteLinkTitle: '招待リンク',
    enmusubiInviteLinkDescription: 'このリンクを知っている住人が開くと、あなたに友達申請を送れます。',
    enmusubiCopyLink: 'コピー',
    enmusubiQrTitle: 'QRコードで交換',
    enmusubiQrDescription: '対面でQRコードを読み取ると、素早く友達になれます。',
    enmusubiScanButton: 'QRコードを読み取る',
    enmusubiScanScreenTitle: 'QRコードを読み取る',
    inviteScreenTitle: '友達申請',
    inviteConfirmDescriptionTemplate: (rhingSeed) =>
        '@$rhingSeedの住人に友達申請を送りますか？',
    inviteScreenSendButton: '友達申請を送る',
    inviteScreenGoHome: 'ホームに戻る',
    inviteScreenInvalid: 'このリンクは無効です',
    groupMenuProfileCard: 'プロフィールカード',
    groupMenuMemberList: 'メンバー一覧',
    groupMenuCreateInvite: '招待リンク作成',
    groupMenuManageRoles: 'ロール管理',
    groupMenuManagePermissions: '権限管理',
    groupPermissionMatrixHint:
        '上のロールを選ぶと、そのロールの権限を切り替えられます。「全員」は、全メンバーに最初から付いている権限です。他のロールはそこへ追加で付与されます。長は常に全ての権限を持ちます。権限を変更出来るのは「権限の管理」を持つメンバーだけです。',
    groupPermissionMatrixHintWide:
        '左のロールを選ぶと、そのロールの権限を切り替えられます。「全員」は、全メンバーに最初から付いている権限です。他のロールはそこへ追加で付与されます。長は常に全ての権限を持ちます。権限を変更出来るのは「権限の管理」を持つメンバーだけです。',
    groupPermissionColumnOwner: '長',
    groupPermissionColumnEveryone: '全員',
    groupMenuOpenSettings: '広場の設定',
    groupMenuLeave: '退会',
    groupRoleListEmpty: 'まだロールが有りません',
    groupRoleCreateDialogTitle: 'ロールを追加',
    groupRoleEditDialogTitle: 'ロールを編集',
    groupRoleDialogNameLabel: 'ロール名',
    groupRoleColorInvalid: '「#RRGGBB」の形式で入力して下さい',
    groupRoleColorNone: '色を設定しない',
    groupRolePermissionsLabel: '権限',
    groupPermissionLabel: (permission) => switch (permission) {
      'manageRooms' => '寄合の管理',
      'manageRoles' => 'ロールの管理',
      'manageReadReceipts' => '既読機能のオン/オフ',
      'manageJoinRequests' => '参加リクエストの承認・却下',
      'createInvite' => '招待リンクの作成',
      'manageBots' => 'BOTの管理',
      'managePermissions' => '権限の管理',
      'moderateMembers' => 'メンバーのタイムアウト',
      'playBgm' => '通話にBGMを流す',
      'manageEmojis' => '絵文字の作成・管理',
      'manageNotices' => 'お触れの管理',
      'postNotices' => 'お触れへの投稿',
      'manageBoards' => '談論の管理',
      'editProfileCard' => 'プロフィールカードの編集',
      _ => permission,
    },
    groupMenuEmojis: '絵文字',
    emojiManageTitle: '絵文字の管理',
    emojiSlotsUsed: (used, limit) => '$used / $limit枠を使用中',
    emojiAddButton: '絵文字を追加',
    emojiPickImageButton: '画像を選ぶ',
    emojiNameLabel: '名前',
    emojiSectionGroup: 'この広場',
    emojiSectionStandard: '標準',
    emojiSectionRecent: '最近使った絵文字',
    emojiGroupNames: [
      '顔と感情',
      '人と体',
      '動物と自然',
      '食べ物と飲み物',
      '旅行と場所',
      '活動',
      '物',
      '記号',
      '旗',
    ],
    emojiSearchHint: '絵文字を検索',
    emojiPickerEmpty: '該当する絵文字が有りません',
    emojiNameHelp: '2〜32文字。本文では:名前:と書きます',
    emojiRenameTitle: '名前を変更',
    emojiDeleteConfirm: (name) => ':$name:を削除しますか？ 過去のメッセージの表示には影響しません',
    emojiEmpty: '絵文字がまだ有りません',
    emojiErrorFull: '絵文字の枠がいっぱいです。広場に極みの人がいると、枠が増えます',
    emojiErrorDuplicate: '同じ名前の絵文字が既に有ります',
    emojiErrorNoPermission: '絵文字を管理する権限が有りません',
    emojiErrorGeneric: '絵文字を保存できませんでした',
    emojiSaveButton: '保存',
    emojiCancelButton: 'キャンセル',
    emojiDeleteButton: '削除',
    emojiPickerTabLabel: 'この広場の絵文字',
    emojiCropTitle: '絵文字の範囲を選ぶ',
    emojiCropHint: 'ドラッグで位置、ピンチ（PCはホイール）で大きさを変えられます',
    emojiCropChangeImage: '画像を変更',
    emojiCropConfirm: '決定',
    emojiErrorUnavailable: '絵文字の機能は、サーバーの更新が済むまで使えません',
    emojiNameInvalid: '文字・数字・_だけ使えます（2文字以上）',
    groupRoleEveryoneNote: 'このロールは全員に自動で適用されます。削除・名前の変更は出来ません',
    callVideoFailed: '映像をオンに出来ませんでした。カメラが他のアプリで使われていないか、許可されているか確認して下さい',
    callBgmTitle: 'BGM',
    callBgmAdd: '曲を追加',
    callBgmEmpty: '曲が有りません。「曲を追加」でこの端末に登録出来ます（サーバーには送られません）',
    callBgmOtherPlaying: (title) => '$titleを再生中です。あなたが再生すると入れ替わります',
    callBgmVolume: '音量',
    callBgmStop: '止める',
    callBgmRemove: '削除',
    callBgmAddFailed: '曲を追加出来ませんでした',
    callBgmSelectedCount: (count) => '$count件を選択中',
    callBgmSelectAll: '全て選択',
    callBgmClearSelection: '選択を解除',
    callBgmDeleteSelected: '選んだ曲を削除',
    callBgmDisc: (number) => 'Disc $number',
    callBgmTabAlbums: 'アルバム',
    callBgmTabArtists: 'アーティスト',
    callBgmRewind10: '10秒戻す',
    callBgmForward10: '10秒送る',
    callBgmVolumeDown: '音量を下げる',
    callBgmVolumeUp: '音量を上げる',
    callScreenShare: '画面を共有',
    callScreenShareStop: '画面共有を中止',
    callScreenDeliveryFailed: '相手に画面共有が届いていません',
    callScreenShareLinuxNote:
        'Linuxでは、スピーカーから鳴っている音を全部送ります（アプリは選べません）。通話の相手の声も含まれるので、ヘッドホンの使用をおすすめします。',
    callScreenShareLinuxNoMonitor:
        'Linuxのブラウザでは、他のアプリの音は送れません。タブを共有すると、そのタブの音は送れます。他のアプリの音を送るには、今後Linuxのアプリ版で対応予定です。',
    callScreenShareAndroidAudioNote:
        '端末の音は、あなたの声に混ざって届きます。Spotifyなど、音の取り込みを許可していないアプリの音は送れません。',
    callScreenDeliveryRetry: 'やり直す',
    callScreenShareChange: '画面共有を変更',
    callScreenShareQuality: '画面共有の画質',
    callScreenShareFps: 'フレームレート',
    callScreenShareResolution: '解像度',
    callScreenShareAudio: '音声も共有',
    callScreenShareKiwami: '極み',
    callScreenShareKiwamiOnly: '高画質（1080p以上・60FPS）は、極みプランで使えます。',
    callScreenShareNoAudio:
        '音声を取得できませんでした。共有の選択画面で「タブ」を選び、「タブの音声も共有」にチェックしてください（Linuxはタブのみ対応です）。映像だけを共有します。',
    callScreenShareAudioHint: '音声は、タブの共有（Windowsは画面全体も）で取れます。',
    callScreenShareAudioOnly: '音声だけ共有（映像を送らない）',
    callScreenShareMuteMic: '共有中は自分のマイクをミュートにする',
    callScreenShareVolume: '共有された音声の音量',
    callScreenShareHint: '人数が多い時は、画質を下げると安定します。',
    callScreenShareYourScreen: 'あなたの画面',
    callScreenSharingNow: '画面を共有しています',
    callScreenPreviewLiveTooltip: 'リアルタイムで表示（画面全体を共有中は重くなります）',
    callScreenPreviewStillTooltip: '静止画に戻す（1秒ごとに更新）',
    callMicUnavailableLabel: 'マイクを使えません',
    callMicUnavailableBanner:
        'ほかのアプリがマイクを使っているため、声が相手に届いていません。そのアプリの通話を終了してください',
    callMicBusyAtJoinBanner:
        'ほかのアプリがマイクを使っている可能性があります。声が届かない時は、そのアプリの通話を終了してください',
    callVolume: '音量',
    callScreenShareReceiving: '画面共有を受信しています…',
    callScreenShareReceiveFailed: '画面共有を受信できません。相手に共有をやり直してもらってください。',
    settingsMicDenoiseTitle: '通話のノイズ除去',
    settingsMicDenoiseDescription:
        'マイクの雑音（キーボード・扇風機・テレビなど）を、AIで減らします。音声は端末の外へ出しません。次の通話から反映されます。ブラウザ版のみ。',
    callIncomingVoice: '音声通話の着信',
    callIncomingVideo: 'ビデオ通話の着信',
    callBgmTabFavorites: 'お気に入り',
    callBgmFavoriteAdd: 'お気に入りに入れる',
    callBgmFavoriteRemove: 'お気に入りから外す',
    callBgmFavoritesEmpty: 'お気に入りの曲はまだありません。曲の★を押すと、ここに並びます。',
    callBgmFavoriteSelected: '選んだ曲をお気に入りに入れる',
    callBgmUnfavoriteSelected: '選んだ曲をお気に入りから外す',
    callBgmUnknownArtist: 'アーティスト不明',
    callBgmArtistPhotoSet: 'アーティスト写真を設定',
    callBgmArtistPhotoChange: '写真を変更',
    callBgmArtistPhotoRemove: '写真を削除',
    callBgmAddFolder: 'ディレクトリを追加',
    callBgmImporting: (done, total) => '追加中 $done / $total',
    callBgmNoAudioInFolder: 'そのディレクトリに、音声ファイルが見つかりませんでした',
    callBgmNothingPlaying: '曲を選ぶと、ここで再生します',
    callBgmTotalDuration: (time) => '合計 $time',
    callBgmPrevious: '前の曲',
    callBgmNext: '次の曲',
    callBgmPause: '一時停止',
    callBgmResume: '再生',
    callBgmAllTracks: 'すべての曲',
    callBgmAlbumNameHint: 'アルバム名',
    callBgmSearchHint: '曲名・アーティストで検索',
    callBgmSearchNoResults: '該当する曲がありません',
    callBgmSearchClear: '検索を消す',
    callBgmRename: '名前を変更',
    callBgmDeleteAlbum: 'アルバムを削除（曲は残ります）',
    callBgmNoAlbum: 'アルバムなし',
    callBgmPlayAll: '全て再生',
    callBgmOrderInOrder: '順番に再生（アルバム内をくり返す）',
    callBgmOrderNextAlbum: '順番に再生（終わったら次のアルバムへ）',
    callBgmOrderShuffle: 'シャッフル',
    callBgmOrderRepeatOne: '1曲をくり返す',
    callBgmHeadphones: '相手に聞こえるBGMは、あなたにも聞こえます。スピーカーだとマイクが拾って響くので、イヤホンをおすすめします',
    callBgmTrackCount: (count) => '$count曲',
    callBgmResumeLast: (title, position) => '前回の続き: $title（$position〜）',
    callBgmBack: '戻る',
    callBgmAlbumEmpty: '曲が有りません。「曲を追加」で、このアルバムに登録出来ます',
    callBgmCreate: '作成',
    callBgmTabPlaylists: 'プレイリスト',
    callBgmNewPlaylist: 'プレイリストを作成',
    callBgmPlaylistNameHint: 'プレイリスト名',
    callBgmDeletePlaylist: 'プレイリストを削除（曲は残ります）',
    callBgmPlaylistEmpty: '曲が有りません。曲を選んで「プレイリストへ追加」で登録出来ます',
    callBgmPlaylistsNone: 'プレイリストが有りません。「プレイリストを作成」で作れます',
    callBgmAddToPlaylist: 'プレイリストへ追加',
    callBgmRemoveFromPlaylist: 'プレイリストから外す',
    callSoundboardAdd: 'サウンドを追加',
    callSoundboardEmpty: 'サウンドがありません。追加すると、自分のどの語らいでも使え、追加した語らいの全員も使えます',
    callSoundboardAddFailed: '効果音を追加できませんでした',
    callSoundboardTooLarge: '効果音は2MBまでです',
    callSoundboardFull: '追加できるサウンドは、無料プランで5個、極みプランで10個までです',
    callSoundboardMine: 'マイサウンド',
    callSoundboardShared: 'この語らいのサウンド',
    callSoundboardVolume: '音量',
    callSoundboardSearchHint: '検索',
    callSoundboardUploadTitle: 'サウンドをアップロード',
    callSoundboardEditTitle: 'サウンドを編集',
    callSoundboardFile: 'ファイル',
    callSoundboardChooseFile: 'ファイルを選択',
    callSoundboardBrowse: '閲覧',
    callSoundboardName: 'サウンド名',
    callSoundboardNameHint: 'サウンド名',
    callSoundboardCancel: 'キャンセル',
    callSoundboardUpload: 'アップロード',
    callSoundboardSave: '保存',
    callSoundboardNoResults: '見つかりませんでした',
    groupRoleDeleteConfirmTitle: 'このロールを削除しますか？',
    groupRoleDeleteConfirmButton: '削除する',
    groupRoleNoneLabel: 'ロール未設定',
    groupRolePickerTitle: 'ロールを選択',
    groupRoleMembersLabel: 'メンバー',
    groupRoleAssignAllLabel: '全員に付与',
    groupRoleJoinLabel: '新しく参加した人に、自動で付ける',
    groupRolePriorityTitle: 'ロールの優先順位',
    groupRolePriorityHint: '上にあるロールほど呼び名の色が優先されます',
    groupRoomRolePriorityMenuItem: 'この寄合の色優先順位を設定',
    groupRoomRolePriorityResetButton: '広場全体の設定に戻す',
    groupRoomPostOverrideMenuItem: 'この寄合の送信権限を設定',
    groupRoomPostOverrideTitle: '送信の権限',
    groupRoomPostOverrideHint:
        'ロールごとに、この寄合へのメッセージの送信を許可・禁止します。許可と禁止が重なった時は、許可が優先されます。長は常に送信できます。',
    groupRoomPostOverrideInherit: '指定なし',
    groupRoomPostOverrideAllow: '許可',
    groupRoomPostOverrideDeny: '禁止',
    groupRoomPostDenied: 'この寄合には、あなたのロールでは送信できません',
    groupMenuEnableMultipleRooms: '寄合機能をオン',
    dmMenuEnableMultipleRooms: '寄合機能をオン',
    groupSettingsDefaultMuteLabel: '通知オフ',
    groupSettingsDefaultMuteHint: '寄合毎に「この寄合独自の設定」をオンにすると個別に上書き出来ます',
    groupSettingsDefaultReadReceiptsLabel: '既読機能',
    groupSettingsDefaultReadReceiptsHint: '寄合毎に「この寄合独自の設定」をオンにすると個別に上書き出来ます',
    readReceiptsCountOnlyLabel: '既読は人数だけ表示',
    readReceiptsCountOnlyHint: '誰が読んだかは表示せず、読んだ人数だけを出します',
    groupRoomReadReceiptsCountOnly: '既読を人数だけにする',
    groupRoomReadReceiptsShowNames: '既読者を表示する',
    groupSettingsHistoryVisibleLabel: '加入前のメッセージを新規メンバーに見せる',
    groupSettingsHistoryVisibleHint:
        'オフの間、新しく加入した人は加入後のメッセージだけが見えます（添付ファイルを含む。アルバム・ノート・カレンダー・投票は対象外）。寄合毎に「この寄合独自の設定」をオンにすると個別に上書き出来ます',
    groupRoomHistoryVisibleShow: '加入前のメッセージを新規メンバーに見せる',
    groupRoomHistoryVisibleHide: '加入前のメッセージを新規メンバーに見せない',
    webhookMenuLabel: 'BOT',
    webhookTitle: 'BOT',
    webhookDescription:
        'URLにPOSTすると、選んだ寄合にBOTとして投稿されます。URLを知っている人は誰でも投稿出来る為、他の人に共有しないで下さい。',
    webhookEmpty: 'BOTはまだありません',
    webhookCreateButton: 'BOTを作成',
    webhookNameLabel: '名前（BOT名として表示されます）',
    webhookRoomLabel: '投稿先の寄合',
    webhookCreateConfirm: '作成',
    webhookCreatedTitle: 'BOTを作成しました',
    webhookUrlOnceWarning: 'このURLは今しか表示されません。必ず今コピーして保管して下さい。',
    webhookCopyUrl: 'URLをコピー',
    webhookCopied: 'コピーしました',
    webhookCurlLabel: '使い方の例（curl）',
    webhookDeleteTitle: 'このBOTを削除しますか？',
    webhookDeleteBody: '削除すると、このURLからは投稿できなくなります。',
    webhookDeleteConfirm: '削除する',
    webhookLastUsed: (when) => '最終使用: $when',
    webhookNeverUsed: '未使用',
    webhookCreateFailed: 'BOTを作成出来ませんでした',
    botCreate: '連携を作成',
    botNameLabel: 'BOTの名前（表示名）',
    botCreatedTitle: 'トークン',
    botTokenOnceWarning: 'このトークンは1度しか表示されません。今のうちにコピーして保管してください。',
    botCopyToken: 'トークンをコピー',
    botCopied: 'コピーしました',
    botRotate: 'トークンを再発行',
    botDelete: '削除',
    botDeleteTitle: 'このBOTを削除しますか？',
    botDeleteBody: 'BOTは追加されている全ての広場から外れ、トークンは使えなくなります。',
    botFailed: '操作できませんでした',
    botUsageTitle: 'AIエージェントで使う手順',
    botUsageStep1: '① トークンをコピーして保存する。\nこの画面を閉じるともう見られません。',
    botUsageStep2: '② ターミナルを開いて、次のコマンドを実行する。トークンは入力済みです。Node.js が必要です。',
    botUsageStep3: '③ AIエージェントに「DaiDai の新着を見て、返信が要るものに返信して」と頼む。',
    botUsageAdvanced: '直接 API を呼ぶ場合',
    botUsageMore: '詳細',
    botApiLabel: '使い方（curl）',
    chatBotAddedNotice: (name) => 'BOT「$name」が追加されました。これ以降のメッセージを読めます',
    chatBotRemovedNotice: (name) => 'BOT「$name」が外されました',
    assistantTitle: 'AIエージェント連携',
    aiBadgeLabel: 'AI',
    assistantDescription:
        '自分のAIエージェント（Claude Codeなど）が、自分の参加している全ての広場・一対のメッセージを読み、返信できるようにします。会話ごとの追加や、相手の同意は要りません。\n・読めるのは、自分が画面で見られる範囲です（過去の履歴を含みます。自分が非表示にしたメッセージと、ブロックした相手との一対は除きます）。\n・返信は「自分の呼び名（その語らいでの呼び名）」に「AI」のラベルを付け、アイコンは自分のものに「AI」マークを重ねて投稿されるので、人間の発言と区別できます。自分には通知されません。\n・トークンは5個まで作れます。作成・再発行の直後に1度だけ表示されます。\n・会話の相手の発言が、選んだAIの提供元へ送られます。ご注意ください。',
    assistantCreate: '連携を作成',
    groupRoomCustomSettingsLabel: 'この寄合独自の設定',
    groupRoomCustomSettingsHint:
        'オンにすると、通知・既読・ロールの優先順位・加入前メッセージの公開を広場全体の設定より優先してこの寄合だけ個別に設定出来ます',
    dmMenuOpenSettings: '一対の設定',
    dmSettingsTooltip: '一対の設定',
    roomModeToggleLockedHint: '寄合が複数ある為、1つにまとめてからオフに出来ます',
    profileCardPickerLabel: '使うプロフィールカード',
    profileCardPickerStandardOption: '標準',
    profileCardPickerStandardOptionWithName: (name) => '$name（標準）',
    settingsProfileCardAssignmentTitle: '会話毎のプロフィールカード',
    settingsProfileCardAssignmentHint:
        '標準カード以外を使っている語らいだけがここに表示されます。\n＋から新しく設定出来ます。',
    settingsProfileCardAssignmentEmpty: '標準以外のカードを使っている語らいは有りません',
    conversationProfileCardMenuLabel: '自分のプロフィールカード',
    dmPartnerProfileCardMenuLabel: '相手のプロフィールカード',
    workshopConversationCardAddDialogTitle: 'カードを個別に設定する語らいを選ぶ',
    workshopConversationCardAddEmpty: '設定出来る語らいが有りません',
    workshopConversationCardSearchHint: '名前で検索',
    groupSettingsTooltip: '広場の設定',
    groupTransferOwnershipMenuItem: '長を譲渡する',
    groupTransferOwnershipConfirmTitle: '長を譲渡しますか？',
    groupTransferOwnershipConfirmMessage: '再度長になるには譲渡してもらう必要があります。',
    groupTransferOwnershipConfirmButton: '譲渡',
    groupProfileCardNameLabel: '広場名',
    groupProfileCardDescriptionLabel: '一言',
    groupMemberListTitle: 'メンバー一覧',
    groupMemberListPendingSection: '参加リクエスト',
    joinRequestBannerLabel: (count) => '参加リクエストが$count件あります',
    groupMemberListMembersSection: 'メンバー',
    groupInviteDialogTitle: '招待リンク',
    groupInviteDialogDescription: 'このリンクを知っている人が開くと、長の承認を経てこの広場に参加出来ます。',
    groupLeaveConfirmTitle: '広場から退会しますか？',
    groupLeaveConfirmMessage: '退会すると、この広場のメッセージは見られなくなります。',
    groupLeaveButton: '退会する',
    groupLeaveOwnerError: '長（オーナー）は退会出来ません',
    groupDeleteMenuLabel: '広場を削除',
    groupDeleteConfirmTitle: '広場を削除しますか？',
    groupDeleteConfirmMessage:
        '削除すると全ての寄合・メッセージ・ロールが完全に失われ、元に戻せません。'
        '参加している全員がこの広場にアクセスできなくなります。長のみ実行出来ます。',
    groupDeleteButton: '削除する',
    groupJoinScreenTitle: '広場への参加',
    groupJoinInvalid: 'この招待リンクは無効です',
    groupJoinAlreadyMember: '既にこの広場のメンバーです',
    groupJoinPending: '参加リクエストを送信済みです。長の承認をお待ちください',
    groupJoinDeclined: '参加リクエストは承認されませんでした。この語らいは削除出来ます',
    groupJoinDeclinedSubtitle: '承認されませんでした',
    groupJoinDismissButton: '削除する',
    groupJoinDescriptionTemplate: (groupName) =>
        '「$groupName」への参加をリクエストしますか？長が承認すると参加出来ます。',
    groupJoinNoApprovalDescriptionTemplate: (groupName) =>
        '「$groupName」に参加しますか？承認は不要で、直ぐに参加出来ます。',
    groupJoinRequestButton: '参加をリクエストする',
    groupJoinNowButton: '参加する',
    groupSettingsRequiresApprovalLabel: '参加に承認が必要',
    groupSettingsRequiresApprovalHint: 'オフにすると、招待リンクを知っている人は誰でもすぐ参加出来ます',
    groupJoinRequestSent: '参加リクエストを送信しました。長の承認をお待ちください',
    groupJoinOpenGroup: '広場を開く',
    groupJoinRetry: '再読み込み',
    settingsDeleteAccountConfirmTitle: 'アカウントを削除しますか？',
    settingsDeleteAccountGraceOption: '30日後に削除',
    settingsDeleteAccountGraceOptionSubtitle: '30日以内に再ログインすれば取り消せます',
    settingsDeleteAccountImmediate: '今直ぐ削除',
    settingsDeleteAccountImmediateOptionSubtitle: 'この操作は取り消せません',
    settingsDeleteAccountCancelButton: 'やめる',
    accountDeleteOwnerGuardTitle: '広場の長を譲渡して下さい',
    accountDeleteOwnerGuardMessage:
        '以下の広場で長を務めています。アカウントを削除する前に、'
        'それぞれ別のメンバーへ長を譲渡して下さい。',
    accountDeleteOwnerGuardCleared: '全ての広場で長を譲渡しました。削除を続けられます。',
    accountDeleteOwnerGuardContinue: '続ける',
    accountRestoreTitle: 'アカウントを復元しますか？',
    accountRestoreMessage: (remainingDays) =>
        'あと$remainingDays日で、サーバーから全ての情報が完全に削除されます。',
    accountRestoreButton: 'アカウントを復元する',
    accountRestoreSignOutButton: 'サインアウト',
    accountSuspendedTitle: 'アカウントが停止されています',
    accountSuspendedMessage: '運営により、このアカウントは利用を停止されています。',
    accountSuspendedSignOutButton: 'サインアウト',
    authLoadErrorTitle: '読み込みに失敗しました',
    authLoadErrorMessage: '住人情報の読み込みに失敗しました。通信状況をご確認の上、もう一度お試しください。',
    authLoadErrorRetryButton: '再試行',
    authLoadErrorSignOutButton: 'サインアウト',
    chatAccountDeletedNotice: (label) => '$labelがアカウントを削除しました。',
    chatAccountDeletedDeleteConversationPrompt: '語らいを削除しますか？',
    chatAccountDeletedYesButton: 'はい',
    chatAccountDeletedNoButton: 'いいえ',
    chatAccountDeletedConfirmTitle: '本当によろしいですか？',
    chatAccountDeletedConfirmButton: '削除する',
    chatNoMoreHistory: 'これ以上の履歴は有りません',
    roomListAddDialogTitle: (term) => '$termを追加',
    roomListAddButton: '追加',
    roomListDeleteConfirmTitle: (term) => 'この$termを削除しますか？',
    roomListDeleteConfirmButton: '削除',
    roomRenameLabel: (term) => '$termの名前を変更',
    roomMenuDeleteLabel: (term) => '$termを削除',
    roomDeleteLastRoomError: '最後の1つの寄合は削除出来ません',
    roomFeatureDisableLabel: (term) => '$term機能を無くす',
    roomFeatureEnableLabel: (term) => '$term機能を元に戻す',
    dmMenuDeleteConversation: (term) => '$termの削除',
    chatAddToAlbumAction: 'アルバムに登録',
    albumButtonTooltip: 'アルバム',
    albumListTitle: 'アルバム',
    albumListEmptyMessage: 'まだアルバムが有りません',
    albumCreateButtonLabel: '新しいアルバム',
    albumCreateDialogTitle: 'アルバムを作成',
    albumNameFieldHint: 'アルバム名',
    albumDeleteAction: 'アルバムを削除',
    albumDeleteConfirmTitle: 'アルバムを削除しますか？',
    albumDeleteConfirmMessage: 'このアルバム内の画像・動画も全て削除されます。この操作は取り消せません。',
    albumItemCountLabel: (count) => '$count件',
    albumRemoveItemAction: 'アルバムから削除',
    albumRemoveItemConfirmTitle: 'アルバムから削除しますか？',
    albumRemoveItemConfirmMessage: 'この操作は取り消せません。',
    albumPickerTitle: 'アルバムに登録',
    albumPickerCreateNewOption: '新しいアルバムを作成',
    albumAddedSnackbarMessage: 'アルバムに登録しました',
    albumAddFailedSnackbarMessage: 'アルバムへの登録に失敗しました',
    albumAddSourceDeviceLabel: '端末から',
    albumAddSourceMessageLabel: 'メッセージから',
    albumMessagePickerTitle: 'メッセージから選ぶ',
    albumMessagePickerEmptyMessage: 'まだ画像・動画のメッセージが有りません',
    commonCreate: '作成',
    calendarFullScreenTitle: 'カレンダー',
    calendarPopupEmptyMessage: '今後の予定は有りません',
    calendarOpenMonthTooltip: '月表示を開く',
    calendarTodayButton: '今日',
    calendarCreateDialogTitle: '予定を作成',
    calendarEditDialogTitle: '予定を編集',
    calendarTitleFieldHint: 'タイトル',
    calendarDescriptionFieldHint: '説明（任意）',
    calendarLocationFieldHint: '場所（任意）',
    calendarAllDayLabel: '終日',
    calendarStartLabel: '開始',
    calendarEndLabel: '終了',
    calendarDeleteAction: '予定を削除',
    calendarDeleteConfirmTitle: '予定を削除しますか？',
    calendarDeleteConfirmMessage: 'この操作は取り消せません。',
    calendarRsvpSectionTitle: '出欠状況',
    calendarRsvpStatusAttending: '参加',
    calendarRsvpStatusNotAttending: '不参加',
    calendarRsvpStatusLate: '遅刻',
    calendarRsvpStatusUndecided: '未定',
    calendarRsvpStatusNoResponse: '未回答',
    calendarRsvpNoteFieldHint: '備考（任意）',
    calendarRsvpMySectionTitle: '自分の回答',
    calendarRsvpSaveButton: '回答を保存',
    calendarEventCreatedMessageLabel: '予定が追加されました',
    calendarEventCreatedMessageConfirmAction: '確認する',
    noticeTargetDeletedLabel: '削除済み',
    calendarTaskBannerLabel: (title) => '予定「$title」の参加確認が未回答です',
    calendarRsvpEnabledLabel: '参加確認をする',
    calendarRsvpPerDayLabel: '1日毎に参加確認する',
    calendarRsvpDeadlineLabel: '回答期限',
    calendarRsvpDeadlineNoneLabel: '期限なし',
    calendarRsvpDeadlinePassedLabel: '（期限切れ）',
    calendarRsvpDeadlinePassedNotice: '回答期限を過ぎた為、回答出来ません。',
    calendarSyncStatusPendingLabel: '同期待ち',
    calendarSyncStatusSyncedLabel: 'Googleカレンダーに反映済み',
    calendarSyncStatusFailedLabel: '同期に失敗しました',
    calendarSyncStatusSkippedLabel: '未連携',
    calendarSyncOptInDialogTitle: 'Googleカレンダーと同期しますか？',
    calendarSyncOptInDialogMessage:
        'この語らいで追加した予定（タイトル・日時・場所・説明）が、あなたのGoogleカレンダーに追加されるようになります。設定からいつでも変更出来ます。',
    calendarSyncOptInAcceptButton: '同期する',
    calendarSyncOptInDeclineButton: '今は同期しない',
    settingsGoogleCalendarSyncSectionTitle: '連携',
    settingsGoogleCalendarSyncLabel: 'Googleカレンダー連携',
    settingsGoogleCalendarSyncDisconnectAction: '連携を解除',
    settingsGoogleCalendarSyncDisconnectConfirmTitle: '連携を解除しますか？',
    settingsGoogleCalendarSyncDisconnectConfirmMessage:
        '以後、DaiDaiで追加した予定はGoogleカレンダーに反映されなくなります。Google側の許可自体を取り消したい場合は、Googleアカウントの設定から行って下さい。',
    calendarSyncSetupIncompleteError:
        'Googleカレンダー連携の準備がまだ完了していません。しばらくお待ちください。',
    calendarSearchTooltip: '検索',
    calendarSearchHint: '予定・日程調整を検索',
    calendarSearchEmptyLabel: '見つかりませんでした',
    calendarMoreEventsLabel: (count) => '他$count件',
    calendarCategorySettingsTooltip: '種類の設定',
    calendarCategoryListTitle: '予定・日程調整の種類',
    calendarWeekStartLabel: '週の始まり',
    calendarEndBeforeStartError: '終了日時は開始日時より後にして下さい',
    calendarWeekStartSunday: '日曜日',
    calendarWeekStartMonday: '月曜日',
    calendarSystemLabel: '暦',
    calendarSystemFollowGlobal: '標準',
    calendarSystemGregorian: '西暦',
    calendarSystemJapanese: '和暦',
    calendarSystemNote: '暦は自分の画面の表示だけに使います。\n他の人の画面や予定の日時は変わりません。',
    holidayKindPublic: '祝日',
    holidayKindObservance: '祭日',
    holidayKindReligious: '宗教上の祝日',
    holidaySettingsTitle: '祝日・祭日',
    holidayRegionJapan: '日本の祝日',
    holidayObservancesLabel: '祭日(世界共通の行事)',
    holidayReligionChristian: 'キリスト教の祝日',
    holidayReligionBuddhist: '仏教の祝日',
    calendarSettingsFolderTitle: 'カレンダー',
    calendarSettingsDefaultNote:
        'ここで決めた設定が、全てのカレンダーの標準になります。\n語らい毎に変えることも出来ます。',
    calendarSettingsThisChatTitle: 'この語らいでの設定',
    calendarCategoryListEmpty: 'まだ種類が有りません',
    calendarCategoryCreateDialogTitle: '種類を追加',
    calendarCategoryEditDialogTitle: '種類を編集',
    calendarCategoryDialogNameLabel: '種類名',
    calendarCategoryColorInvalid: '「#RRGGBB」の形式で入力して下さい',
    calendarCategoryDeleteConfirmTitle: 'この種類を削除しますか？',
    calendarCategoryDeleteConfirmButton: '削除する',
    calendarCategoryNoneLabel: '種類なし',
    calendarCategoryPickerLabel: '種類',
    calendarAddChoiceDialogTitle: '予定の追加方法を選んで下さい',
    calendarAddChoiceEventOption: '予定を追加',
    calendarAddChoiceEventSubtitle: '日時が確定した予定を追加する',
    calendarAddChoiceCoordinationOption: '日程を調整',
    calendarAddChoiceCoordinationSubtitle: '候補日を出して都合を募る',
    scheduleCoordinationCreateDialogTitle: '日程調整を作成',
    scheduleCoordinationAddCandidateButton: '候補日を追加',
    scheduleCoordinationCandidatePickerTitle: '候補日を選択',
    scheduleCoordinationCandidateCountLabel: (count) => '候補$count件',
    scheduleCoordinationVoteYes: '○',
    scheduleCoordinationVoteMaybe: '△',
    scheduleCoordinationVoteNo: '×',
    scheduleCoordinationCandidatesSectionTitle: '候補日',
    scheduleCoordinationCreatedMessageLabel: '日程調整が開始されました',
    scheduleCoordinationCreatedMessageConfirmAction: '回答する',
    scheduleCoordinationTaskBannerLabel: (title) => '日程調整「$title」に未回答です',
    scheduleCoordinationFinalizeAction: 'この日程で確定する',
    scheduleCoordinationFinalizeConfirmTitle: 'この日程で確定しますか？',
    scheduleCoordinationFinalizeConfirmMessage: '選んだ候補日で通常の予定を作成します。',
    scheduleCoordinationFinalizedLabel: (dateLabel) => '確定: $dateLabel',
    scheduleCoordinationOpenEventAction: '予定を開く',
    scheduleCoordinationDeleteAction: '日程調整を削除',
    scheduleCoordinationDeleteConfirmTitle: '日程調整を削除しますか？',
    pollCreateDialogTitle: '投票を作成',
    pollQuestionFieldHint: '質問内容を入力して下さい',
    pollOptionFieldHint: '選択肢を入力',
    pollModeOptionsLabel: '選択肢',
    pollModeMaruBatsuLabel: '二択',
    pollAddOptionButton: '選択肢を追加',
    pollSetDeadlineCheckboxLabel: '回答期限を設定',
    pollAllowMultipleChoicesCheckboxLabel: '複数選択可',
    pollAnonymousCheckboxLabel: '匿名投票',
    pollAllowAddingOptionsCheckboxLabel: '選択肢の追加を許可',
    pollMinimumOptionsError: '選択肢は2件以上入力して下さい',
    pollCreatedMessageLabel: '投票が開始されました',
    pollCreatedMessageConfirmAction: '投票する',
    pollTaskBannerLabel: (title) => '投票「$title」に未回答です',
    taskBannerHideConfirmTitle: 'バナーから非表示にしますか？',
    taskBannerHideConfirmMessage: 'あなたの画面にのみ適用されます。他の参加者には引き続き表示され、削除は行われません。',
    taskBannerHideAction: '非表示にする',
    pollVoteButton: '投票する',
    pollChangeVoteButton: '投票を変更',
    pollAnonymousNotice: '匿名投票の為、投票者は表示されません。',
    pollDeleteAction: '投票を削除',
    pollDeleteConfirmTitle: '投票を削除しますか？',
    pollListTitle: '投票',
    pollListEmptyMessage: 'まだ投票が有りません',
    pollResponseCountLabel: (count) => '$count件の回答',
    pollClosedBadgeLabel: '終了',
    pollSingleChoiceHint: '1つ選んで下さい',
    pollMultipleChoiceHint: '複数選べます',
    pollRemainingTimeLabel: (d) => d.inDays >= 1
        ? 'あと${d.inDays}日'
        : d.inHours >= 1
        ? 'あと${d.inHours}時間'
        : 'あと${d.inMinutes < 1 ? 1 : d.inMinutes}分',
    noteCreatedMessageLabel: 'ノートが作成されました',
    noteCreatedMessageOpenAction: '開く',
    noteListTitle: 'ノート',
    noteListEmptyMessage: 'まだノートが有りません',
    noteUntitledLabel: '無題のノート',
    noteTitleFieldHint: 'タイトル',
    noteTypeMarkdownLabel: 'マークダウン',
    noteTypeJamLabel: 'jam',
    noteJamTextHint: '文字を入力',
    noteDrawClearConfirm: '描いた線に加えて、付箋とテキストも全て消えます。消しますか？',
    noteDrawClearStrokesConfirm: '描いた線だけを消します。付箋とテキストは残ります。消しますか？',
    noteDrawClearConfirmButton: '消去する',
    noteDrawNothingToExport: '描画が有りません',
    noteDrawColorHint: '#RRGGBB',
    noteDownloadFailed: 'ダウンロードに失敗しました',
    noteDownloadDefaultName: 'ノート',
    noteDeleteAction: 'ノートを削除',
    noteDeleteConfirmTitle: 'ノートを削除しますか？',
    noteMenuHeading2: '見出し2',
    noteMenuHeading1: '見出し1',
    noteMenuBold: '太字',
    noteMenuStrikethrough: '取り消し線',
    noteMenuCode: 'コード',
    noteMenuLink: 'リンク',
    noteMenuUndo: '元に戻す',
    noteMenuRedo: 'やり直す',
    noteMenuHeading3: '見出し3',
    noteMenuBulletedList: '箇条書き',
    noteMenuNumberedList: '番号リスト',
    noteMenuQuote: '引用',
    noteMenuAttachment: '添付ファイル',
    noteMenuImage: '画像',
    noteMenuVideo: '動画',
    noteMenuAudio: '音声',
    noteMenuFile: 'ファイル',
    noteMenuEmbed: 'URL',
    noteMenuTable: '表',
    noteMenuDivider: '区切り線',
    noteMenuTableOfContents: '目次',
    noteSelectionCut: '切り取り',
    noteSelectionCopy: 'コピー',
    noteSelectionPaste: '貼り付け',
    noteInsertTooltip: '挿入',
    noteModeToReadLabel: '閲覧モードにする',
    noteModeToEditLabel: '編集モードにする',
    scheduledSendOptionSilent: '通知なしで送信',
    scheduledSendOptionSchedule: '送信を予約',
    scheduledPickerHelp: '送信予約の日時',
    scheduledChipLabel: (when) => '$when に送信',
    scheduledListMenuLabel: (count) => '送信予約（$count件）',
    scheduledListTitle: '送信予約',
    scheduledListEmpty: '送信予約はありません',
    scheduledRescheduleAction: '日時を変更',
    scheduledCancelAction: '取り消す',
    scheduledCancelConfirm: '送信予約を取り消しますか？',
    scheduledFailedNotMember: '送れませんでした（この会話に参加していません）',
    scheduledFailedMissing: '送れませんでした（会話が見つかりません）',
    scheduledFailedInvalid: '送れませんでした',
    scheduledLimitReached: (max) => '送信予約は1つの寄合につき$max件までです',
    scheduledTimeTooSoon: '1分以上先の日時を選んでください',
    deadlineInPastError: '期限は今より後の日時を選んでください',
    scheduledAdded: '送信予約に追加しました',
    scheduledAttachmentKind: '添付',
    scheduledEditAction: '内容を編集',
    scheduledEditTitle: '送信予約を編集',
    scheduledEditHint: 'メッセージ',
    scheduledEditEmpty: '文字か添付を入れてください',
    scheduledEditFailed: '保存できませんでした',
    noteSelectedPrefix: '選択',
    noteCharsUnit: '文字',
    noteBlockMoveTooltip: 'ドラッグして移動',
    noteEmbedUrlPromptTitle: 'URLを埋め込み',
    noteEmbedUrlPromptHint: 'https://...',
    noteEmbedUrlPromptConfirm: '埋め込む',
    noteTableOfContentsEmpty: '見出しが有りません',
    settingsPasscodeLockToggleLabel: 'パスコードロック',
    settingsPasscodeLockDescription:
        '有効にすると、アプリを起動するたびにパスコード（又は生体認証）の入力が必要になります。',
    settingsPasscodeBiometricToggleLabel: '生体認証で解除',
    settingsPasscodeChangeButton: 'パスコードを変更',
    passcodeSetupTitle: 'パスコードを設定',
    passcodeSetupEnterPrompt: '6桁のパスコードを入力して下さい',
    passcodeSetupConfirmPrompt: 'もう一度入力して確認して下さい',
    passcodeSetupMismatchError: 'パスコードが一致しません',
    passcodeSetupConfirmButton: '設定',
    passcodeCurrentPrompt: '現在のパスコードを入力して下さい',
    passcodeIncorrectError: 'パスコードが違います',
    passcodeLockScreenTitle: 'パスコードを入力',
    passcodeLockScreenBiometricButton: '生体認証でやり直す',
    passcodeLockScreenForgotButton: 'パスコードを忘れた場合',
    passcodeLockoutMessageTemplate: (seconds) => 'しばらくお待ちください（あと$seconds秒）',
    passcodeForgotDialogTitle: 'パスコードを忘れた場合',
    passcodeForgotDialogMessage:
        'サインアウトすると、この端末のパスコードは解除されます。再度ログインすると、また設定し直せます。',
    passcodeForgotDialogConfirmButton: 'サインアウト\nしてリセット',
    createGroupTitle: '広場を作る',
    createGroupNameLabel: '広場の名前',
    createGroupNameRequiredError: '広場の名前を入力して下さい',
    createGroupMultiRoomTitle: '寄合を複数作成する',
    customEmojiInsertButton: '入力欄に入れる',
    createGroupMultiRoomSubtitle:
        'オフの場合、寄合は1つだけになりサイドバーは出ません。設定は全てハンバーガーメニューから行えます（後から複数に切り替え可能）',
    createGroupNextButton: '次へ',
    createGroupMemberStepTitle: 'メンバーを友達から選びます。選ばなくても作れて、後から追加できます',
    createGroupSearchLabel: '名前で検索',
    createGroupNoFriends: '友達がいません。このまま作成して、後からメンバーを追加できます',
    createGroupNoMatch: '該当する友達が見つかりません',
    createGroupFriendsLoadError: (error) => '友達一覧の取得に失敗しました: $error',
    createGroupSelectedCount: (count) => '$count人選択中。自分を含めて計${count + 1}人',
    genericErrorMessage: 'エラーが発生しました',
    genericErrorTemplate: (error) => 'エラーが発生しました: $error',
    notFoundSubtitle: 'お探しのページは見つかりませんでした',
    notFoundBody:
        '本日は存在しないページ特別展を開催しております。\n'
        'お探しのページは見当たりませんでした。\n'
        'URLをご確認の上、常設展示からお探しください。',
    notFoundBackToTop: 'DaiDaiへ戻る',
    notFoundContact: 'お問い合わせ',
    signInFailedTemplate: (error) => 'ログインに失敗しました: $error',
    signInTagline: '整う、守る、私に馴染む。',
    signInWithGoogleButton: 'Googleでログイン',
    signInWithAppleButton: 'Appleでサインイン',
    authGateErrorTemplate: (error) => 'エラー: $error',
    rhingSeedSetupAppBarTitle: 'Rhing Seedを設定',
    rhingSeedSetupIntro: 'あなただけのRhing Seedを決めて下さい。',
    rhingSeedSetupRules: '英数字・.・-・_のみ使用出来ます（大文字小文字は区別されません）。',
    rhingSeedSetupInvalidError: '英数字・.・-・_のみ、1〜20文字で入力して下さい',
    rhingSeedSetupTakenError: 'このRhing Seedはすでに使われています',
    rhingSeedSetupAlreadyRegisteredError:
        'このアカウントには既に住人情報が登録されています。一度サインアウトしてから、もう一度ログインし直して下さい。',
    rhingSeedSetupFailedTemplate: (error) => '登録に失敗しました: $error',
    rhingSeedSetupSubmitButton: '決定',
    residenceSurveyAppBarTitle: 'お住まいの地域',
    residenceSurveyIntro:
        'お住まいの都道府県を教えて下さい。日本にお住まいでない方は「日本以外」を選べます。遠くの人との連絡や、今後の安否確認に使います。',
    residenceSurveyPrivacyNote:
        '現在地は取得しません。入力した内容は自分だけが見られ、相手には居住地も表示されません。設定からいつでも変更出来ます。',
    residenceSurveyLanguageLabel: '表示言語',
    residenceSurveySearchHint: '都道府県名で検索',
    residenceSurveyNoResults: '該当する都道府県が有りません',
    residenceSurveyPrefectureLabel: '都道府県（任意）',
    residenceSurveyNotSelected: '選択しない',
    residenceSurveyOutsideJapan: '日本以外',
    residenceSurveySubmitButton: '決定',
    residenceSurveySaveFailedTemplate: (error) => '保存に失敗しました: $error',
    settingsUsageGuide: '使い方ガイド',
    guideListIntro: '知りたい機能を選んで下さい。',
    guideListDebugNotice:
        'まだデバッグが終わっていないので、ガイドは当てになりません。不具合や分からない点は、「お問い合わせ」からご連絡ください。',
    settingsContact: 'お問い合わせ',
    guideArticleOpen: '記事を読む',
    tutorialStop: 'やめる',
    tutorialNext: '次へ',
    tutorialDoneTitle: 'できました！',
    tutorialDoneClose: '閉じる',
    tutorialStepCounterTemplate: (step, total) => '$step / $total',
    settingsResidence: '居住地',
    termsConsentAppBarTitle: '利用規約・プライバシーポリシーへの同意',
    termsConsentIntro: 'ご利用にあたり、以下の内容をご確認のうえ同意して下さい。',
    termsConsentTermsLink: '利用規約',
    termsConsentPrivacyLink: 'プライバシーポリシー',
    termsConsentDisclaimerLink: '免責事項',
    termsConsentCheckbox: '上記に同意します',
    termsConsentContinueButton: '同意して続ける',
    accountSuspendedRemainingDaysTemplate: (days) => '約$days日',
    accountSuspendedRemainingHoursTemplate: (hours) => '約$hours時間',
    chatJumpNotFoundMessage: '元のメッセージが見つかりません',
    chatReturnToOriginalMessage: '元のメッセージに戻る',
    chatNoMessagesYet: 'まだメッセージは有りません',
    callSummaryStartedAtTemplate: (time, duration) => '$timeから$duration',
    callDurationHoursMinutesTemplate: (hours, minutes) => '$hours時間$minutes分',
    callDurationHoursTemplate: (hours) => '$hours時間',
    callDurationMinutesSecondsTemplate: (minutes, seconds) =>
        '$minutes分$seconds秒',
    callDurationMinutesTemplate: (minutes) => '$minutes分',
    callDurationSecondsTemplate: (seconds) => '$seconds秒',
    callMissedLabel: '不在着信',
    callCancelledLabel: 'キャンセル',
    roomDefaultName: 'メイン',
    talksEmptyDmTemplate: (dmTerm) => 'まだ$dmTermが有りません。上の＋から相手を追加して下さい。',
    talksEmptyGroupTemplate: (plazaTerm) => 'まだ$plazaTermが有りません。上の＋から作成して下さい。',
    settingsHexColorFormatError: '「#RRGGBB」の形式で入力して下さい',
    cameraNotFoundError: 'カメラが見つかりませんでした',
    cameraStartFailedTemplate: (error) => 'カメラを起動出来ませんでした: $error',
    cameraSwitchFailedTemplate: (error) => 'カメラを切り替えられませんでした: $error',
    cameraRetakeButton: '撮り直す',
    cameraSendButton: '送信',
    callStatusCalling: '発信中…',
    callStatusConnecting: '接続中…',
    callStatusActive: '通話中',
    callStatusEnded: '通話終了',
    callCalleeBusy: '相手は通話中です',
    urgentCallConfirmTitle: '緊急で発信しますか',
    urgentCallConfirmBody:
        '相手の端末がおやすみモードでも鳴ります。相手が端末の設定で許可している時だけ届きます。緊急の時だけ使ってください。',
    urgentCallConfirmAction: '緊急で発信',
    switchCallConfirmTitle: '別の通話に切り替えますか',
    switchCallConfirmBody: '今の通話を終了して、この通話に入ります。同時に入れる通話は1つだけです。',
    switchCallConfirmAction: '切り替える',
    settingsUrgentCallTitle: '緊急の着信をおやすみモード中も鳴らす',
    settingsUrgentCallDescription:
        '相手が通話ボタンを長押しして発信した緊急の着信だけを、おやすみモード中も鳴らします。端末の「おやすみモードの許可」が必要です。',
    settingsUrgentCallAllowed: '許可済み',
    settingsUrgentCallNotAllowed: '未許可。端末の設定で許可してください',
    settingsUrgentCallOpenSettings: '端末の設定を開く',
    callConnectionUnstableEllipsis: '接続が不安定です…',
    callConnectionUnstable: '接続が不安定です',
    callEstablishing: '通信を確立しています…数秒お待ちください',
    callEstablishingSlow: 'つながりにくい場合は、一度退出して入り直してください',
    callEstablishingGroup: '他の参加者との通信を確立しています…数秒お待ちください',
    callStatusEstablishing: '通信を確立中…',
    callPeerConnecting: '接続中…',
    callFullMessageTemplate: (max) => 'この通話は満員です（上限$max人）',
    callDeclineButton: '拒否',
    callAnswerButton: '応答',
    groupCallWaitingForOthers: '他の参加者を待っています…',
    callReturnChip: '通話中 - タップして戻る',
    workshopStandardCardHint:
        '右上の丸いボタンで選んだカードが標準になります。友達申請や広場参加など、指定していない場面では標準のカードが使われます',
    mediaSkipForwardLabel: '+10秒',
    mediaSkipBackwardLabel: '−10秒',
    mediaVideoUnplayableNotice:
        'この端末では、この動画の映像を再生できません。4Kなど画質が高くて重い動画は、映像が再生されないことがあります。しばらくしてからもう一度開くか、ダウンロードして別のアプリで開いてください。',
    groupCallInProgressBannerLabel: (isVideo) =>
        isVideo ? 'ビデオ通話中です。タップして参加' : '通話中です。タップして参加',
    callPresenceNamesTwo: (a, b) => '$a・$b',
    callPresenceNamesMore: (a, others) => '$aほか$others人',
    callPresenceChipLabel: '通話中',
    roomsLoadFailed: '読み込めませんでした',
    roomsLoadRetry: '再読み込み',
    callPinWindow: 'ピン留め',
    callUnpinWindow: 'ピン留めを外す',
    groupProfileCardChangeImage: '画像を変更',
    profileBirthdaySectionTitle: '誕生日',
    profileAddBirthday: '誕生日を登録',
    birthdayYearLabel: '年（任意）',
    birthdayMonthLabel: '月',
    birthdayDayLabel: '日',
    birthdayYearUnset: '指定しない',
    birthdayInvalidError: '存在しない日付です',
    workshopBirthdayFieldLabel: '誕生日',
    workshopRhingSeedFieldLabel: 'Rhing Seed',
    workshopRhingSeedFieldShortLabel: 'Seed',
    settingsSeedSearchableTitle: 'Rhing Seedでの友達追加に表示する',
    settingsSeedSearchableDescription:
        'オフにすると、他の住人が「友達を追加」でRhing Seedを入力しても見つかりません。語らいの検索には影響しません。\n招待リンクとQRコードからは、これまでどおり友達申請出来ます。',
    workshopBirthdayNotRegisteredHint: '蔵で誕生日を登録して下さい',
    workshopFontLabel: 'フォントデザイン',
    workshopFontShortLabel: 'デザイン',
    workshopFontColorLabel: 'フォントカラー',
    workshopFontColorShortLabel: 'カラー',
    switchAccountsSection: 'アカウントの切り替え',
    switchAccountsAdd: 'アカウントを追加',
    switchAccountsAddHint: '別のアカウントを保存して、ワンタップで切り替えられます。最大3つまで。極みの機能です。',
    switchAccountsCurrent: '使用中',
    switchAccountsRemove: '取り外す',
    switchAccountsRemoveTitle: 'このアカウントを取り外しますか？',
    switchAccountsRemoveBody:
        'この端末に保存した切り替えの情報を消します。アカウント自体は消えません。もう一度使うには、ログインして追加し直してください。',
    switchAccountsTrustTitle: 'この端末にアカウントを保存しますか？',
    switchAccountsTrustBody: '保存すると、この端末でワンタップで切り替えられます。共有の端末では、保存しないでください。',
    switchAccountsTrustConfirm: '保存して追加',
    switchAccountsLimit: '保存できるアカウントは3つまでです。',
    switchAccountsKiwamiBody: 'アカウントの追加は、極みの機能です。',
    switchAccountsKiwamiLapsed: '極みの契約が切れているため、アカウントを切り替えられません。',
    switchAccountsReloginNeeded: '切り替えられませんでした。このアカウントでもう一度ログインしてください。',
    switchAccountsFailed: 'アカウントを切り替えられませんでした。',
    switchAccountsAdded: 'アカウントを追加しました。',
    switchAccountsAddFailed: 'アカウントを追加できませんでした。',
    switchAccountsAddingBanner: '追加するアカウントでログインしてください。',
    switchAccountsSavedTitle: '保存したアカウントで続ける',
    switchAccountsCancelAdd: '追加をやめる',
    switchAccountsLongPressHint: 'アカウントを長押しすると、取り外し・ログアウトできます',
    switchAccountsLogoutTitle: 'このアカウントからログアウトしますか？',
    switchAccountsLogoutBody:
        'この端末に保存した切り替えの情報を消し、保存した別のアカウントへ切り替えます。アカウント自体は消えません。もう一度使うには、ログインして追加し直してください。',
    switchAccountsLogout: 'ログアウト',
    switchAccountsSwitching: '切り替えています…',
    switchAccountsCallNotEntered: '通話に入れませんでした。通話が既に終わった可能性が有ります。',
  );

  static final enGB = Strings._(
    navTalk: 'Talks',
    navProfile: 'Profile',
    navSettings: 'Settings',
    navAccount: 'Accounts',
    yokochoInfoCount: 'Stickers',
    yokochoInfoCategory: 'Category',
    yokochoInfoPublished: 'Published',
    yokochoInfoTags: 'Tags',
    yokochoNoteUse: 'Once you get it, you can use this sticker pack in DaiDai.',
    yokochoNoImage: 'No image',
    navYokocho: 'Yokocho',
    yokochoSearchHint: 'Search stickers',
    yokochoFilterAll: 'All',
    yokochoFilterOwned: 'Owned',
    yokochoFilterFavourites: 'Favourites',
    yokochoFilterCart: 'Cart',
    yokochoEmpty: 'No stickers here',
    yokochoFree: 'Free',
    yokochoAcquire: 'Get',
    yokochoAcquired: 'Added to your stickers',
    yokochoAcquireFailed: 'Couldn’t get this sticker',
    yokochoOwnedBadge: 'Owned',
    yokochoAddFavourite: 'Add to favourites',
    yokochoRemoveFavourite: 'Remove from favourites',
    yokochoAddCart: 'Add to cart',
    yokochoRemoveCart: 'Remove from cart',
    yokochoAcquireAllFree: 'Get all free stickers in cart',
    yokochoEnding: 'Ending soon',
    yokochoSignInNeeded: 'Sign in to use this',
    addMenuDmTitleTemplate: (dmTerm) => 'Start a $dmTerm',
    addMenuDmSubtitle: 'Add someone to talk to one-on-one',
    addMenuGroupTitleTemplate: (plazaTerm) => 'Create a $plazaTerm',
    addMenuGroupSubtitle: 'Make a group with several people (or just yourself)',
    talksSearchHint: 'Search',
    talksSearchNoResults: 'No matches found',
    talksSearchSectionMessages: 'Messages',
    talksSearchScreenTitle: 'Search',
    settingsFolderAccount: 'Account',
    settingsFolderApplication: 'Look and feel',
    settingsFolderDesign: 'Colour',
    settingsFolderLanguage: 'Language',
    settingsFolderNotifications: 'Notifications',
    settingsNotificationsEnableTitle: 'Push notifications',
    settingsNotificationsEnableSubtitle:
        'Get notified of new messages even while the app is closed (Web and Android only)',
    settingsNotificationsPermissionDeniedError:
        "Notification permission wasn't granted. Please check your browser/OS settings.",
    settingsNotificationsDeviceTitle:
        'Receive other accounts’ notifications too',
    settingsNotificationsDeviceSubtitle:
        'While this is on, this device receives notifications for every account saved on it. Turn it off to receive notifications only for the account you are using. When you switch to another account, the notifications you receive switch to that account too. Your other devices are not affected.',
    settingsFolderTalk: 'Talk',
    settingsNavChipsTitle: 'Menu chips',
    settingsNavChipsDescription:
        'Change the order and alignment of the menu: left, centre or right along the bottom on narrow screens, top, centre or bottom along the left edge on wide screens.',
    settingsNavChipsAlignmentTitle: 'Alignment',
    settingsNavChipsAlignmentNarrowTitle: 'Alignment (portrait)',
    settingsNavChipsAlignmentWideTitle: 'Alignment (landscape)',
    settingsNavChipsAlignmentSyncNote:
        'This alignment is also used for the position of the Settings and Profile lists.',
    settingsNavChipsAlignStart: 'Left',
    settingsNavChipsAlignCenter: 'Centre',
    settingsNavChipsAlignEnd: 'Right',
    settingsNavChipsAlignTop: 'Top',
    settingsCategoryListVerticalTitle:
        'Vertical position of the Settings and Profile lists',
    settingsCategoryListHorizontalTitle:
        'Horizontal position of the Settings and Profile lists',
    settingsCategoryListVerticalWideTitle:
        'Vertical position of the Settings and Profile lists',
    settingsCategoryListVerticalTop: 'Top',
    settingsCategoryListVerticalCenter: 'Centre',
    settingsCategoryListVerticalBottom: 'Bottom',
    settingsNavChipsAlignBottom: 'Bottom',
    settingsNavChipsOrderTitle: 'Order (drag to rearrange)',
    settingsNavChipsAccountTitle: 'Show the Accounts tab',
    settingsNavChipsAccountSubtitle:
        'Shown in portrait when you have two or more saved accounts (this device only)',
    settingsNavChipsYokochoTitle: 'Show the Yokocho tab',
    settingsNavChipsYokochoSubtitle:
        'Browse and get stickers inside the app (this device only)',
    settingsCallJoinCameraTitle: 'Turn the camera on when joining a video call',
    settingsCallJoinCameraSubtitle:
        'When off, you join video calls you answer or join with your camera off (audio only). You can turn it on at any time during the call. This doesn\'t affect one-to-one video calls you start yourself.',
    settingsFolderSupport: 'Support',
    settingsAnnouncements: 'Letters',
    settingsCommunity: 'Join the Rhing community',
    communityPromptBody:
        'A place where people who use DaiDai gather. Why not start by saying hello?',
    communityPromptLater: 'Not now',
    communityPromptJoin: 'Join',
    settingsAboutApp: 'About this app',
    settingsAppVersion: 'Version',
    settingsTermsOfService: 'Terms of Service',
    settingsPrivacyPolicy: 'Privacy Policy',
    settingsDisclaimer: 'Disclaimer',
    settingsOpenSourceLicenses: 'Open Source Licences',
    settingsBlockedUsersTitle: 'Blocked users',
    settingsBlockedUsersEmpty: 'No blocked users',
    settingsBlockedUsersLoadFailed: 'Could not load',
    settingsBlockedUsersUnblock: 'Unblock',
    settingsBlockedUsersShowMoreTemplate: (remaining) =>
        'Show more ($remaining more)',
    settingsAccentColor: 'Accent colour',
    settingsAccentColorGekigaHint:
        'Used as the background colour in Gekiga UI style.',
    settingsAppearanceGekigaLockedHint:
        'Cannot be changed while the Gekiga UI style is selected',
    settingsAppearance: 'Background',
    settingsAppearanceLight: 'Chalk',
    settingsAppearanceDark: 'Dark',
    settingsAppearanceSystem: 'Match device',
    darkVariantStandard: 'Ink',
    darkVariantSoft: 'Slate',
    darkVariantBlack: 'Jet',
    settingsColorCode: 'Colour code',
    settingsColorPresets: 'Presets',
    settingsTextColorTitle: 'Font colour',
    settingsTextColorDescription:
        'Set the text colour for the current background using a colour code. Choosing a colour too close to the background will make text hard to read.',
    settingsTextColorGekigaDescription:
        'Set the colour of text outside the blocks using a colour code. Text on the black blocks is always white.',
    settingsTextColorLightLabel: '',
    settingsOnAccentColorLabel: 'On accent',
    settingsOnAccentColorAuto: 'Auto',
    settingsTextColorDarkLabel: '',
    settingsCustomColorRegister: 'Save this colour',
    settingsCustomColorLimitReachedTemplate: (max) =>
        'You can save up to $max colours',
    settingsCustomColorDeleteConfirmTitle: 'Delete this colour?',
    settingsCustomColorDeleteConfirmButton: 'Delete',
    settingsLogout: 'Log out',
    settingsDisplayLanguage: 'Language',
    settingsTimeFormat: 'Time display',
    settingsTimeFormat24h: '24-hour',
    settingsTimeFormat12h: '12-hour',
    settingsSubUI: 'Style',
    settingsUIDescription: 'Choose how the whole app looks.',
    settingsUiStyleFlatLabel: 'Flat',
    settingsUiStyleGekigaLabel: 'Gekiga',
    settingsUiStyleGlassLabel: 'Glass',
    settingsUiStyleBlockLabel: 'Woodcut',
    settingsUiStyleChalkLabel: 'Chalk',
    settingsUiStyleKinariLabel: 'Paper grain',
    settingsUiStyleSlantLabel: 'Slant',
    settingsDesignPin: 'Pin',
    settingsDesignUnpin: 'Unpin',
    settingsThemePackFallbackTemplate: (reason) =>
        'The design pack could not be loaded, so the standard woodcut was restored. $reason',
    settingsThemePackSuspendedNotice:
        'The design pack you were using has been withdrawn from distribution, so the standard woodcut was restored.',
    settingsThemePackUpdateAvailable: 'A new version is available',
    settingsCustomAppearanceInvalid: 'Enter a 6-digit colour code.',
    settingsBackgroundPresetBoard: 'Blackboard',
    settingsChatLayoutTitle: 'Message display',
    settingsChatLayoutSideBySide: 'You on the right, others on the left',
    settingsChatLayoutSideBySideDescription:
        "Hides your own avatar. In a direct message, also hides the other "
        "person's avatar and nickname (still shown in group chats). "
        "This only changes your own screen, not how others see the chat.",
    settingsChatLayoutAllLeft: 'Everyone on the left',
    settingsChatLayoutAllLeftDescription:
        'Always shows both your own and the other person\'s avatar and '
        'nickname. This only changes your own screen, not how others see '
        'the chat.',
    settingsSlideTransitionTitle: 'Screen transitions',
    settingsSlideTransitionSlideBlur: 'Slide and blur',
    settingsSlideTransitionSlide: 'Slide',
    settingsSlideTransitionSuck: 'Suck in',
    settingsSlideTransitionPop: 'Pop',
    settingsSlideTransitionDraw: 'Draw',
    settingsSlideTransitionSweep: 'Dash',
    settingsAnimationTitle: 'Animation',
    settingsAnimationDescription:
        'Choose whether icons turn, items grow and shrink, and so on.\nBy default, this follows your device setting. Once you switch it, it follows your choice from then on.\nSelection movement and screen transitions follow their own settings.',
    settingsAnimationToggle: 'Use animation',
    chatAttachmentExpired:
        'This attachment was deleted because its storage period has passed',
    settingsTalksListLayoutTitle: 'Talks list layout',
    settingsTalksListLayoutNote:
        'Saved separately for portrait and landscape orientation. On a computer with a wide, landscape window, the list is always shown in a split view regardless of this setting.',
    settingsTextSizeTitle: 'Text size',
    settingsTextSizeSubtitle:
        'Changes the size of the text throughout the app. The width and icons of the icon and room list grow with it. Saved on this device only.',
    settingsTextSizeExtraSmall: 'Extra small',
    settingsTextSizeSmall: 'Small',
    settingsTextSizeMedium: 'Medium',
    settingsTextSizeLarge: 'Large',
    settingsTextSizeExtraLarge: 'Extra large',
    settingsIconSplitAdjustTitle: 'Adjust widths',
    settingsIconSplitAdjustButton: 'Adjust widths',
    settingsIconSplitAdjustNote:
        'Press and hold a divider line, or press the block below, then drag the divider lines in the talks list to change its width (double-tap to reset, press and hold again to finish). Saved on this device only.',
    settingsBackgroundParticlesTitle: 'Background particles',
    settingsBackgroundParticlesSubtitle:
        'Shows drifting particles and lines in the background. Lines reach out towards your pointer or finger. Saved to your account and applied on your other devices too.',
    settingsSlidePickTitle: 'Press and slide to choose',
    settingsSlidePickSubtitle:
        'Press a menu chip or a talks button and slide your finger, then lift it over your choice. Turn this off to tap once at a time.',
    settingsTabSwitchTransitionTitle: 'Use for tab switching',
    settingsTabSwitchTransitionSubtitle:
        'When on, switching with the menu chips, by tapping, sliding or swiping, also uses the motion chosen above.',
    settingsWaterMotionTitle: 'Selection motion',
    settingsMotionLiquid: 'Liquid',
    settingsMotionImpact: 'Impact',
    settingsMotionFlicker: 'Flicker',
    settingsMotionNone: 'None',
    settingsMotionRing: 'Circle',
    settingsMotionDraw: 'Draw',
    settingsMotionSlide: 'Slide',
    settingsWaterMotionSubtitle:
        'Choose how the selection moves.\nLiquid: separate chips, colour flows in like a liquid.\nDraw: separate chips, colour is painted with a pen.\nCircle: one bar, with a circle around the selected chip.\nNone: separate chips, switching instantly.\nThis ignores the device setting to reduce motion.',
    settingsTalksListMirrorTitle: 'Flip left and right',
    settingsTalksListMirrorSubtitle:
        'With "Icon + room list", puts the icon column on the right and the messages on the left.',
    settingsRoomListSwipeTitle: 'Swiping the room list',
    settingsRoomListSwipeNote:
        'What happens when you swipe sideways on the room list of "Icons + room list" on a phone held upright. Saved on this device only.',
    settingsRoomListSwipeOpenTitle: 'Open the messages',
    settingsRoomListSwipeOpenDescription:
        'Swipe left to open the messages of the selected room. Swipe right first to move to the neighbouring tab.',
    settingsRoomListSwipeTabTitle: 'Switch the menu tab',
    settingsRoomListSwipeTabDescription:
        'Swiping either way moves to the neighbouring tab. Tap a room to open its messages.',
    settingsTalksListLayoutStandard: 'Icon only',
    settingsTalksListLayoutStandardDescription:
        'Shows each Direct and Plaza as an icon in a single vertical list.',
    settingsTalksListLayoutIconSplit: 'Icons + room list',
    settingsTalksListLayoutIconSplitDescription:
        'Shows an icon list on the left and the selected chat\'s room list '
        'on the right.',
    settingsFontDesign: 'Font design',
    fontDesignHannariMinchoLabel: 'Hannari Mincho',
    fontDesignKagurazakaLabel: 'Kagurazaka',
    fontDesignKiwiMaruLabel: 'Kiwi Maru',
    fontDesignShipporiMinchoLabel: 'Shippori Mincho',
    fontDesignNotoSansJpLabel: 'Noto Sans JP',
    fontDesignNotoSerifJpLabel: 'Noto Serif JP',
    fontDesignGenShinGothicLabel: 'GenShin Gothic',
    fontDesignGenJyuuGothicLabel: 'GenJyuu Gothic',
    fontDesignRoundedMPlusLabel: 'Jikasei Rounded M+',
    fontDesignGochikakutto851Label: '851 Gochikakutto',
    fontDesignMakinas4FlatLabel: 'Makinas 4 Flat',
    fontDesignKurobaraCinderellaLabel: 'Kurobara Cinderella',
    fontDesignPigmo01Label: 'Pigmo 01',
    fontDesignKeifontLabel: 'Keifont',
    fontDesignPopRumCuteLabel: 'PopRum Cute',
    fontDesignZenKakuGothicNewLabel: 'Zen Kaku Gothic New',
    fontDesignZenOldMinchoLabel: 'Zen Old Mincho',
    fontDesignZenMaruGothicLabel: 'Zen Maru Gothic',
    fontDesignKleeOneLabel: 'Klee One',
    fontDesignYomogiLabel: 'Yomogi',
    fontDesignKaiseiDecolLabel: 'Kaisei Decol',
    fontDesignBizUdpMinchoLabel: 'BIZ UDPMincho',
    fontDesignBizUdGothicLabel: 'BIZ UDGothic',
    fontDesignChikaraDzuyoku851Label: '851 Chikara-dzuyoku',
    fontDesignChikaraYowaku851Label: '851 Chikara-yowaku',
    fontDesignKiwamiExclusiveNotice: 'Premium only',
    kiwamiOnlyTitle: 'This is a Premium feature',
    kiwamiOnlyFontBody: 'This font is available with the paid Premium plan.',
    kiwamiOnlyReadReceiptsBody:
        'Hiding read receipts is available with the paid Premium plan.',
    kiwamiOnlyClose: 'Close',
    kiwamiUnavailableOnStore: 'This feature is not available in this app.',
    kiwamiOnlyProfileLimitBody:
        'With Premium you can make up to 10 profile cards, save up to 7 social links, and show up to 5 links on each card.',
    workshopMoreWithKiwami: 'Make more cards with Premium (up to 10)',
    workshopMoveEarlier: 'Move earlier',
    calendarGoogleNotSynced:
        'Your reply is saved. It hasn’t been added to Google Calendar yet',
    calendarGoogleSyncNow: 'Add now',
    sharePreparing: 'Preparing to share',
    groupRoomNotificationsLabel: 'Notifications',
    groupRoomReadReceiptsLabel: 'Read receipts',
    workshopMoveLater: 'Move later',
    kiwamiPurchase: 'Get Premium',
    kiwamiSectionTitle: 'Subscription',
    kiwamiManage: 'Manage subscription (cancel, change card)',
    kiwamiManageTitle: 'Manage subscription',
    kiwamiManageExplain:
        'You can cancel here. Changing your card and undoing a cancellation are done on the payment service Stripe. Press the button below to open it in a new tab.',
    kiwamiManageOpenButton: 'Open the management page',
    kiwamiCancelButton: 'Cancel subscription',
    kiwamiCancelConfirmTitle: 'Cancel your subscription?',
    kiwamiCancelConfirmBody:
        'You can keep using it until the end of the period you have paid for. It will not renew after that.',
    kiwamiCancelConfirmAction: 'Cancel subscription',
    kiwamiCancelDone: 'Subscription cancelled',
    kiwamiCancelFailed: 'Could not cancel. Please try again later.',
    kiwamiStatusChecking: 'Checking your subscription',
    kiwamiStatusUnavailable: 'Could not get your subscription status',
    kiwamiStatusNone:
        'No Stripe subscription was found. It cannot be managed here.',
    kiwamiStatusGranted:
        'Subscribed. It was granted by the operator, not purchased, so it cannot be managed here.',
    kiwamiStatusActive: (date) => 'Subscribed. Your next renewal is on $date.',
    kiwamiStatusCancelScheduled: (date) =>
        'Cancelled. You can keep using it until $date.',
    kiwamiStatusPastDue:
        'Subscribed, but your payment is overdue. Please check your card.',
    kiwamiStatusEnded: 'Your subscription has ended.',
    kiwamiManageFailed:
        'No subscription was found. If you have not purchased it or it was granted by the operator, it cannot be managed here.',
    kiwamiManageUnavailable:
        'Could not open subscription management. Please try again later.',
    fontDesignShowMoreTemplate: (remaining) => 'Show more ($remaining more)',
    fontDesignSameAsSystemLabel: 'Same as system',
    profileFontDesignSectionTitle: 'Font design',
    profileAddFontDesign: 'Add a font design',
    profileFontDesignDialogTitle: 'Add a font design',
    profileFontDesignDialogEditTitle: 'Edit font design',
    settingsSubSound: 'Sound',
    settingsSoundRingtoneTitle: 'Ringtone',
    settingsSubCallDisplay: 'Calls',
    settingsCallMiniTitle: 'Mini display after leaving the call screen',
    settingsCallMiniVideoLabel: 'Small window with video',
    settingsCallMiniBarLabel: 'Chip',
    settingsCallMiniNoneLabel: 'Show nothing',
    settingsCallMiniNoneHint:
        'This setting applies to this device only. If you show nothing, tap the call mark on the room to return to the call (on a phone, you can also use the notification)',
    settingsCallPipTitle: 'Picture-in-picture when leaving the app (Android)',
    settingsCallPipVideoLabel: 'Only with video or screen sharing',
    settingsCallPipAlwaysLabel: 'Always',
    settingsCallPipNeverLabel: 'Never',
    settingsCallPipHint:
        'Picture-in-picture only appears after going back to the home screen first. It does not appear when you switch straight to another app from the recent apps screen, because of an Android limitation',
    settingsRingtoneEnabledTitle: 'Play the ringtone',
    settingsRingEnabledSubtitle:
        'This setting applies to this device only. When off, no sound plays (Android call notifications also stop vibrating)',
    settingsSoundNotificationTitle: 'Notification sound',
    soundPresetRetroLabel: 'Retro',
    soundPresetMarimbaLabel: 'Marimba',
    soundPresetClassicLabel: 'Classic',
    soundPresetFutureLabel: 'Future',
    soundPresetChimeLabel: 'Chime',
    soundPresetPopLabel: 'Pop',
    soundPresetHappyLabel: 'Happy',
    soundUploadOptionLabel: 'Upload',
    soundUploadTooLargeError: 'File is too large (must be 5MB or smaller)',
    soundUploadUnsupportedFormatError:
        'Unsupported format (choose mp3, wav, m4a, ogg, or aac)',
    settingsAccountInfoSection: 'Account information',
    settingsRhingSeedLabel: 'Rhing Seed',
    settingsRhingSeedChange: 'Change Rhing Seed',
    rhingSeedChangeNotice:
        'You can change your Rhing Seed once every 100 days. Your previous Rhing Seed is reserved for 60 days, so nobody else can take it. During that time, invitation links and QR codes made with the previous Rhing Seed are forwarded to the new one (use the new Rhing Seed to sign in).',
    rhingSeedChangeNewLabel: 'New Rhing Seed',
    rhingSeedChangeSubmit: 'Change',
    rhingSeedChangeSameError: 'This is already your Rhing Seed',
    rhingSeedChangeTooSoonTemplate: (date) =>
        'You can change it again from $date',
    rhingSeedChangeFailedTemplate: (error) => 'Could not change it: $error',
    rhingSeedChangeDone: 'Your Rhing Seed has been changed',
    settingsSecurity: 'Security',
    settingsTwoFactor: 'Two-factor authentication',
    twoFactorEnabledStatus: 'Enabled',
    twoFactorDisabledStatus: 'Disabled',
    twoFactorSetupDialogTitle: 'Set up two-factor authentication',
    twoFactorSetupDescription:
        'Scan the QR code with an authenticator app (e.g. Google Authenticator), or enter the secret key manually, then enter the 6-digit code shown.',
    twoFactorSecretKeyLabel: 'Secret key',
    twoFactorCodeLabel: 'Code',
    twoFactorEnrollButton: 'Enable',
    twoFactorInvalidCodeError: 'That code is not correct',
    twoFactorDisableConfirmTitle: 'Disable two-factor authentication?',
    twoFactorDisableConfirmMessage:
        'You will no longer be asked for a code when signing in.',
    twoFactorDisableConfirmButton: 'Disable',
    twoFactorRequiresRecentLoginError:
        'Please sign in again to confirm, then try again.',
    twoFactorReauthenticateButton: 'Sign in again',
    twoFactorChallengeTitle: 'Enter authenticator code',
    twoFactorChallengeDescription: 'Enter the code shown in your app.',
    twoFactorChallengeConfirmButton: 'Confirm',
    qrLoginDialogTitle: 'Sign in with a QR code',
    qrLoginDialogDescription:
        "Open DaiDai on a device where you're already signed in, then go to "
        'Settings > Account > Sign in with a QR code > Scan a QR code, and scan this. '
        'You can also scan the QR code shown on a signed-in device with the button below.',
    qrLoginComputerDescription:
        'Open DaiDai on a signed-in phone or tablet, then go to Settings > Account > '
        'Sign in with a QR code > Scan a QR code, and scan this.',
    qrLoginExpiredMessage: 'This QR code has expired',
    qrLoginRefreshButton: 'Refresh',
    qrLoginSignInError: 'Sign-in failed',
    passkeyCreateAccountButton: 'Start new with a passkey',
    passkeyCreateAccountNote:
        'Your Google or Apple account is not used. The passkey is saved on this device or in your password manager. If you decline the save prompt, you may be asked for a security key.',
    passkeyCreateWarningTitle: 'If you lose your passkey, you lose access',
    passkeyCreateWarningBody:
        'This account can only be accessed with a passkey. If you lose it, '
        'there is no way to recover the account (DaiDai holds neither an email '
        'address nor a phone number). We recommend registering passkeys on '
        'more than one device. If you lose them all, the account will be lost.',
    passkeyCreateWarningCheckbox:
        'I understand that I cannot get back in if I lose my passkey',
    passkeyCreateWarningContinue: 'Continue',
    passkeyManagementSingleCredentialNote:
        'You have only one passkey. If you lose it, you will not be able to '
        'get back into this account. We recommend registering one on another '
        'device too.',
    passkeyCreateFailed: 'Could not create the passkey. Please try again.',
    passkeySignInButton: 'Sign in with Rhing Seed',
    passkeySignInDialogDescription:
        'Enter your registered Rhing Seed. Leave it blank and tap "Sign in" to choose from your saved passkeys.',
    passkeySignInDialogRhingSeedLabel: 'Rhing Seed (optional)',
    passkeySignInDialogSubmitButton: 'Sign in',
    passkeySignInDialogError:
        'Sign-in failed. Please check your Rhing Seed or passkey.',
    loginLockedMessage: (minutes) =>
        'Sign-in has been paused for a while because of repeated failures. Please wait about $minutes min and try again.',
    passkeySignInDialogErrorNotFound:
        'No account was found for that Rhing Seed.',
    passkeySignInDialogErrorNoPasskey:
        'This account has no passkey registered. After signing in with '
        'Google, you can add one from Settings > Security.',
    qrLoginScanConfirmTitle: 'Allow sign-in on this device?',
    qrLoginScanConfirmMessage: "If you don't recognise this, don't allow it.",
    qrLoginScanConfirmButton: 'Allow',
    qrLoginInvalidQrError: 'Invalid QR code',
    qrLoginApproveError: 'Approval failed. The QR code may have expired.',
    qrLoginScanInstructionMessage:
        'On another device, open the sign-in screen and tap "Sign in with a '
        'QR code", then scan the code it shows with this device.',
    qrLoginScanInstructionButton: 'Start scanning',
    qrLoginScanButton: 'Scan a QR code',
    qrIssueDialogTitle: 'Sign in another device with a QR code',
    qrIssueDialogDescription:
        'On the device you want to sign in, open the DaiDai sign-in screen, choose "Scan a QR code to sign in", and scan this code.',
    qrIssueExpiresHint:
        'This QR code is valid for 2 minutes and can be used once. Do not show it to anyone else.',
    qrIssueRequestTitle: 'Allow this sign-in?',
    qrIssueRequestMessage:
        'Another device is trying to sign in to this account. If you do not recognise it, deny.',
    qrIssueAllow: 'Allow',
    qrIssueDeny: 'Deny',
    qrIssueApproved: 'Sign-in allowed',
    qrIssueError: 'Could not create the QR code',
    qrScanLoginButton: 'Scan a QR code to sign in',
    qrScanLoginInstructionMessage:
        'On a device that is already signed in, open Settings > Account > Security > "Sign in with a QR code" to show a QR code, then scan the code with this device.',
    qrScanLoginWaitingTitle: 'Waiting for permission',
    qrScanLoginWaitingMessage: 'Tap "Allow" on the signed-in device.',
    qrScanLoginDenied: 'Sign-in was not allowed',
    qrScanLoginRequestError:
        'This QR code cannot be used (it may have expired or been used already)',
    settingsPasskey: 'Passkey',
    passkeyManagementListTitle: 'Registered passkeys',
    passkeyManagementEmptyMessage: 'No passkeys are registered yet.',
    passkeyManagementAddButton: '+ Add a new passkey',
    passkeyManagementDeleteConfirmTitle: 'Delete this passkey?',
    passkeyManagementDeleteConfirmMessage:
        "You won't be able to sign in with this device's passkey anymore.",
    passkeyManagementDeleteConfirmButton: 'Yes',
    passkeyManagementLastCredentialWarning:
        'This is your last passkey. If you delete it, you will not be able to '
        'get back into this account (there is no way to recover it).',
    passkeyManagementAddError: 'Failed to add the passkey.',
    passkeyManagementDeleteError: 'Failed to delete the passkey.',
    passkeyManagementRenameError: 'Failed to rename the passkey.',
    passkeyManagementNameDialogTitle: 'Passkey name',
    passkeyManagementNameDialogHint: 'e.g. MacBook passkey (optional)',
    passkeyManagementRenameTooltip: 'Rename',
    settingsQrLogin: 'Sign in with a QR code',
    settingsDeleteAccount: 'Delete account',
    settingsSendKeyTitle: 'Message send key',
    settingsSendKeyEnterToSend: 'Enter to send, Shift+Enter for a new line',
    settingsSendKeyCtrlEnterToSend: 'Enter for a new line, Ctrl+Enter to send',
    settingsSendKeySilentEnterToSend:
        'Ctrl+Enter to send without notifying the recipient',
    settingsSendKeySilentCtrlEnterToSend:
        'Ctrl+Shift+Enter to send without notifying the recipient',
    settingsAdvancedSectionTitle: 'Advanced settings',
    settingsGroupLook: 'Appearance',
    settingsGroupMotion: 'Motion',
    settingsGroupOperation: 'Controls',
    settingsGroupLanguageTime: 'Language and time',
    settingsStickerSendModeTitle: 'Sticker sending method',
    settingsStickerSendModeLine: 'Tap twice to send',
    settingsStickerSendModeLineSubtitle:
        'The first tap shows an enlarged preview; tap the same sticker again to send it',
    settingsStickerSendModeDiscord: 'Tap once to send',
    settingsStickerSendModeDiscordSubtitle:
        'Tapping a sticker sends it immediately',
    settingsDraftSyncTitle: 'Sync drafts across devices',
    settingsDraftSyncSubtitle:
        'Restores in-progress message text when you open the same conversation on another device',
    downloadSavedToPhotos: 'Saved to your photos',
    downloadSavedToFolder: 'Saved to the Downloads folder',
    downloadFailed: 'Could not download',
    settingsSuccessBannerTitle: 'Show success notices',
    settingsSuccessBannerSubtitle:
        'Shows a notice at the top of the screen when something such as forwarding or copying is done. Failure notices are always shown. This setting applies to this device only',
    settingsChatNameLineTitle: 'Show name and members above messages',
    settingsChatNameLineSubtitle:
        'Shows the name of the room, notice room or project board, with the number of members and their icons, above the messages. This applies to this device only',
    back: 'Back',
    friendSearchTitle: 'Add friends',
    friendSearchHint:
        "Enter the other person's Rhing Seed to send a friend request. "
        'Once accepted, you can start talking.',
    friendSearchLabel: "Their Rhing Seed",
    friendSearchButton: 'Send request',
    friendSearchSearchButton: 'Search',
    friendSearchNotFound: 'No member found with that Rhing Seed',
    friendSearchSelf: "You can't send a request to yourself",
    friendRequestSent: 'Friend request sent',
    friendRequestAlreadySent: 'Request already pending',
    friendRequestAlreadyFriends: 'Already friends',
    friendRequestAccept: 'Accept',
    friendRequestDecline: 'Decline',
    userProfileCardSendRequest: 'Send friend request',
    userProfileCardAcceptRequest: 'Accept friend request',
    userProfileCardRequestPending: 'Request sent. Waiting for approval.',
    userProfileCardComposerHint: 'Add a message with your request',
    userProfileCardComposerOptionalNote: 'Optional',
    userProfileCardComposerLimitNote: 'Up to 100 characters',
    userProfileCardComposerLockedHint:
        "You've already sent a friend request. You can't send another until they accept.",
    userProfileCardAcceptNotice:
        'Sending this will accept their friend request.',
    friendRequestIncomingSubtitle: 'They sent you a friend request',
    friendRequestOutgoingSubtitle: 'Waiting for them to accept',
    friendRequestRespondFailed: 'Couldn’t complete that. Please try again',
    friendRequestMessageLabel: 'Message (optional, up to 100 characters)',
    friendRequestRateLimited:
        "You've sent a lot of friend requests recently. Please try again later.",
    accountSuspendedAutoUntilTemplate: (remaining) =>
        'This will be automatically lifted in $remaining.',
    conversationPin: 'Pin',
    conversationUnpin: 'Unpin',
    conversationMute: 'Mute notifications',
    conversationUnmute: 'Unmute notifications',
    conversationBlock: 'Block',
    conversationBlockHint:
        "You won't receive their messages, notifications, calls or friend requests, and they won't know",
    conversationUnblock: 'Unblock',
    contactAliasAction: 'Set a name',
    contactAliasTitle: 'Set a name',
    contactAliasHint: 'A name only you can see',
    contactAliasDescription:
        'They cannot see this. Save it empty, or remove it, to go back to their own name.',
    contactAliasClear: 'Remove',
    contactAliasOriginalTemplate: (name) => 'Their name: $name',
    conversationSortRecent: 'Most recent',
    conversationSortKana: 'Alphabetical',
    conversationSortUnreadFirst: 'Unread first',
    conversationBlockedCannotSend: "You can't send messages while blocked",
    talksListPreviewImage: '[Photo]',
    talksListPreviewMulti: '[Attachments]',
    talksListPreviewVideo: '[Video]',
    talksListPreviewFile: '[File]',
    conversationReadReceiptsDisable: 'Turn off read receipts',
    conversationReadReceiptsEnable: 'Turn on read receipts',
    conversationReadReceiptsDisableConfirmTitle: 'Turn off read receipts?',
    conversationReadReceiptsDisableConfirmMessage:
        'Turning this off will delete all existing read receipt history.',
    conversationReadReceiptsDisableConfirmButton: 'Yes',
    conversationReadReceiptsProposeDisable: 'Propose turning off read receipts',
    conversationReadReceiptsProposeEnable: 'Propose turning on read receipts',
    conversationReadReceiptsBannerWaitingOff:
        'Waiting for approval to turn off read receipts',
    conversationReadReceiptsBannerWaitingOn:
        'Waiting for approval to turn on read receipts',
    conversationReadReceiptsBannerProposedOff: (senderLabel) =>
        '$senderLabel proposed turning off read receipts. Allow it?',
    conversationReadReceiptsBannerProposedOn: (senderLabel) =>
        '$senderLabel proposed turning on read receipts. Allow it?',
    conversationReadReceiptsBannerAcceptButton: 'Allow',
    conversationReadReceiptsBannerDeclineButton: "Don't allow",
    conversationReadReceiptsBannerCancelButton: 'Cancel',
    conversationProposeSeverance: 'Propose severance',
    severanceProposeDialogTitle: 'Propose severance?',
    severanceProposeDialogMessage:
        "If the other person agrees, all conversation history will be "
        "permanently deleted and you'll no longer be friends. Nothing "
        "happens until they agree.",
    severanceProposeButton: 'Yes',
    severanceAcceptDialogTitle: 'Agree to severance?',
    severanceAcceptDialogMessage:
        'Agreeing will permanently delete all conversation history and '
        "end your friendship. This can't be undone.",
    severanceAcceptButton: 'Agree and delete',
    severanceBannerWaitingForOther:
        'Severance proposed. Waiting for the other person to approve.',
    severanceBannerCancelButton: 'Cancel',
    severanceBannerProposedByOther: 'The other person proposed severance',
    severanceBannerDeclineButton: 'Not now',
    severanceBannerDeclinedByOther: 'The other person declined severance',
    severanceBannerDeclinedOkButton: 'OK',
    severanceBannerAcceptButton: 'Agree',
    readReceiptPopupTitle: 'Read by',
    reactionListPopupTitle: 'Reactions',
    chatSelectionModeTitle: (count) => '$count selected',
    chatDeleteConfirmTitle: 'Delete these messages?',
    chatDeleteConfirmMessage:
        "The selected messages will disappear from your account only "
        "(others can still see them). Once everyone has deleted the same "
        "messages, they'll be permanently deleted from the server. This "
        "can't be undone.",
    chatDeleteConfirmButton: 'Delete',
    chatReplyAction: 'Reply',
    chatEditAction: 'Edit',
    chatUnsendAction: 'Unsend',
    chatReactAction: 'React',
    chatCopyAction: 'Copy',
    chatPartialCopyAction: 'Partial copy',
    chatSelectAction: 'Delete messages',
    chatPinAction: 'Pin',
    reportAction: 'Report',
    reportUserAction: 'Report this resident',
    reportGroupAction: 'Report this plaza',
    reportTitleMessage: 'Report this message',
    reportTitleUser: 'Report this resident',
    reportTitleGroup: 'Report this plaza',
    reportIntro:
        'Only our team will see your report. The other person won\'t be told.',
    reportReasonLabel: 'Reason',
    reportReasonHarassment: 'Harassment or abuse',
    reportReasonSpam: 'Spam or advertising',
    reportReasonSexual: 'Sexual content',
    reportReasonChildSafety: 'Child safety concern',
    reportReasonViolence: 'Violence or self-harm',
    reportReasonIllegal: 'Illegal content',
    reportReasonImpersonation: 'Impersonation',
    reportReasonOther: 'Something else',
    reportNoteHint: 'Details (optional)',
    reportSubmit: 'Report',
    reportSentTitle: 'Report received',
    reportSentBody: 'Our team will review it. Thank you for letting us know.',
    reportAlreadySentBody:
        'You\'ve already reported this. Our team will review it.',
    reportFailed: 'Couldn\'t send the report. Please try again in a while.',
    reportTooMany:
        'You\'ve sent too many reports. Please try again in a while.',
    reportClose: 'Close',
    chatUnpinAction: 'Unpin',
    chatPinnedMessagesTooltip: 'Pins',
    chatPinnedMessagesEmpty: 'No pinned messages',
    chatSummaryAction: 'Summarise',
    chatSummarySelectionModeTitle: (count) => '$count to summarise',
    chatSummaryCardTitle: 'Summary by AI',
    chatSummaryLoading: 'Summarising…',
    chatSummaryNoText: 'There is no text to summarise',
    chatSummaryTooLarge:
        'The range is too long. Choose up to 100 messages and 8,000 characters',
    chatSummaryRateLimited:
        'The summary limit has been reached. Please try again later',
    chatSummaryTimeout: 'The summary timed out',
    chatSummaryFailed: 'Could not summarise',
    chatScreenshotAction: 'Screenshot',
    chatScreenshotSelectionModeTitle: (count) => '$count to capture',
    chatScreenshotDialogTitle: 'Take screenshot',
    chatScreenshotBlurCheckboxLabel: 'Blur names and avatars',
    chatScreenshotConfirmButton: 'Capture',
    chatScreenshotErrorMessage: 'Failed to create the screenshot.',
    chatScreenshotSplitMessage: (count) =>
        'Split into $count images because the selection was long.',
    chatScreenshotSavedMessage: (count, path) =>
        'Saved $count screenshot(s) to: $path',
    chatScreenshotSavedToGalleryMessage: (count) =>
        'Saved $count screenshot(s) to your photos.',
    chatScreenshotOpenFolderAction: 'Open folder',
    chatScreenshotPhotoPermissionDeniedMessage:
        'Permission to save photos was denied. Please check your OS settings.',
    chatEditedLabel: 'Edited',
    chatInputHint: 'Type a message...',
    announcementContactFormLabel: 'Questions & Feedback',
    chatReplyingToLabel: (senderLabel) => 'Replying to $senderLabel',
    workshopDeleteCardTitle: (cardName) =>
        cardName.isEmpty ? 'Delete this card?' : 'Delete "$cardName"?',
    workshopDeleteCardBody: 'A deleted card cannot be restored.',
    workshopDeleteCardButton: 'Delete this card',
    workshopReorderTooltip: 'Drag to reorder',
    workshopFocalDone: 'Done',
    workshopFocalReset: 'Reset',
    workshopFocalBackgroundAdjust: 'Adjust background position',
    workshopFocalIconAdjust: 'Adjust icon position',
    workshopFocalCancel: 'Cancel',
    workshopIconBackground: 'Icon background colour',
    workshopIconBackgroundTransparent: 'Transparent',
    workshopIconBackgroundCustom: 'Choose a colour',
    workshopLayoutLabel: 'Layout',
    workshopLayoutBottomLeft: 'Bottom left',
    workshopLayoutBottomCenter: 'Bottom centre',
    workshopLayoutTopLeft: 'Top left',
    workshopLayoutTopRight: 'Top right',
    workshopLayoutCenter: 'Centre',
    workshopLayoutBottomRight: 'Bottom right',
    workshopAlignLabel: 'Align',
    workshopAlignStart: 'Left',
    workshopAlignCenter: 'Centre',
    workshopAlignEnd: 'Right',
    mentionSectionMembers: 'Members',
    mentionSectionRoles: 'Roles',
    mentionEveryoneDescription: (plaza) => 'Notifies everyone in this $plaza.',
    chatEditingLabel: 'Editing message',
    chatUnsendConfirmTitle: 'Unsend this message?',
    chatUnsendConfirmMessage:
        "This message will be completely removed from the other person's "
        "screen too (including read receipts and reactions). This can't "
        "be undone.",
    chatUnsendConfirmButton: 'Unsend',
    chatAttachFile: 'File',
    chatAttachImage: 'Image',
    chatAttachVideo: 'Video',
    chatAttachCapture: 'Capture',
    chatAttachPoll: 'Poll',
    chatNoStickersMessage: 'No stickers yet',
    stickerPackNotFoundMessage: "This sticker couldn't be found.",
    stickerSearchHint: 'Search stickers',
    stickerRecentTab: 'Recently used stickers',
    settingsStickersSection: 'Stickers and design packs',
    settingsManageOwnedStickers: 'Manage stickers and design packs',
    settingsYokochoChipHidden: 'Please show the Yokocho menu chip first.',
    stickerNotOwnedMessage: "You don't own this sticker.",
    chatAttachmentTooLargeMessage: "Files over 2GB can't be sent.",
    chatAttachmentTooManyMessage: (max) =>
        'You can send up to $max at a time. Sending the first $max.',
    chatPendingTrayLimitMessage: (max) =>
        'You can attach up to $max at a time.',
    chatPendingTrayRemoveTooltip: 'Remove',
    chatPendingTraySelectedCount: (count) => '$count selected',
    chatPendingTrayDeleteSelected: 'Delete',
    chatPendingTrayClearSelection: 'Clear selection',
    chatPendingTraySelectLabel: 'Select',
    chatAttachmentBlockedExtensionMessage: "This file type can't be sent.",
    chatAttachmentSendFailedMessage: 'Failed to send.',
    chatResendAction: 'Resend',
    chatAttachmentUploadingLabel: (percent) => 'Uploading… $percent%',
    downloadConfirmTitle: 'Download this file?',
    downloadConfirmMessage: (fileName) => 'Download "$fileName".',
    downloadConfirmButton: 'Download',
    pdfOpenFailed: 'Could not open this PDF',
    mediaForwardTooltip: 'Forward',
    mediaShareTooltip: 'Share',
    forwardDialogTitle: 'Choose where to forward',
    forwardSearchHint: 'Search',
    forwardPreviewTitle: 'Forwarding',
    forwardChooseHint: 'Choose a destination on the left',
    forwardConfirm: 'Forward',
    forwardNoResults: 'No matching destinations',
    forwardRecent: 'Recent',
    forwardBack: 'Back',
    forwardSending: 'Forwarding…',
    forwardDone: 'Forwarded',
    forwardFailed: 'Could not forward',
    pdfPageCount: (count) => count == 1 ? '1 page' : '$count pages',
    pdfDownloadAction: 'Download to open',
    cancel: 'Cancel',
    add: 'Add',
    save: 'Save',
    done: 'Done',
    delete: 'Delete',
    showLess: 'Show less',
    profileIconSection: 'Icons',
    profileBackgroundSection: 'Background',
    profileNicknameHint: (_) =>
        "Friends see the nickname you've selected here instead of your Rhing Seed.",
    profileAddNickname: (_) => 'Add a nickname',
    profileAddStatusMessage: (_) => 'Add a status message',
    profileNicknameDialogTitle: (_) => 'Add a nickname',
    profileNicknameDialogEditTitle: (_) => 'Edit nickname',
    profileNicknameDialogHint: (_) => 'Enter the name shown to friends',
    profileStatusMessageDialogTitle: (_) => 'Add a status message',
    profileStatusMessageDialogEditTitle: (_) => 'Edit status message',
    profileStatusMessageDialogHint: (_) => 'Enter a short status message',
    profileSnsLinkSectionTitle: 'SNS links',
    profileAddSnsLink: 'Add a URL',
    profileSnsLinkDialogTitle: 'Add a URL',
    profileSnsLinkDialogEditTitle: 'Edit URL',
    profileSnsLinkDialogHint: 'https://...',
    profileSnsLinkInvalidError: 'Please enter a valid URL',
    workshopSnsLinkFieldLabel: 'URL',
    profileSaveError: 'Failed to save',
    profileIconUploadError: 'Failed to upload icon',
    profileBackgroundUploadError: 'Failed to upload the background',
    workshopCardNameLabel: 'Card name (private label for you)',
    workshopCardDialogTitleNew: 'Create a profile card',
    workshopCardDialogTitleEdit: 'Edit profile card',
    workshopFieldIcon: 'Icon',
    workshopFieldBackground: 'Background',
    workshopChoiceNone: 'None',
    workshopFontChoiceSystem: 'System',
    workshopChoiceSelected: 'Selected',
    workshopChoiceSelect: 'Select',
    workshopEmptyMaterialHint: 'Nothing registered in your storehouse yet',
    fieldRequiredError: 'Please enter a value',
    enmusubiInviteLinkTitle: 'Invite link',
    enmusubiInviteLinkDescription:
        'Anyone who opens this link can send you a friend request.',
    enmusubiCopyLink: 'Copy',
    enmusubiQrTitle: 'Exchange via QR code',
    enmusubiQrDescription:
        'Scan a QR code in person to become friends quickly.',
    enmusubiScanButton: 'Scan a QR code',
    enmusubiScanScreenTitle: 'Scan a QR code',
    inviteScreenTitle: 'Friend request',
    inviteConfirmDescriptionTemplate: (rhingSeed) =>
        'Send a friend request to @$rhingSeed?',
    inviteScreenSendButton: 'Send friend request',
    inviteScreenGoHome: 'Back to home',
    inviteScreenInvalid: 'This link is invalid',
    groupMenuProfileCard: 'Profile card',
    groupMenuMemberList: 'Member list',
    groupMenuCreateInvite: 'Create invite link',
    groupMenuManageRoles: 'Manage roles',
    groupMenuManagePermissions: 'Manage permissions',
    groupPermissionMatrixHint:
        'Pick a role above to switch its permissions. "Everyone" lists the permissions every member has by default. Other roles add to it. The owner always has every permission. Only members with "Manage permissions" can change them.',
    groupPermissionMatrixHintWide:
        'Pick a role on the left to switch its permissions. "Everyone" lists the permissions every member has by default. Other roles add to it. The owner always has every permission. Only members with "Manage permissions" can change them.',
    groupPermissionColumnOwner: 'Owner',
    groupPermissionColumnEveryone: 'Everyone',
    groupMenuOpenSettings: 'Plaza settings',
    groupMenuLeave: 'Leave',
    groupRoleListEmpty: 'No roles yet',
    groupRoleCreateDialogTitle: 'Add role',
    groupRoleEditDialogTitle: 'Edit role',
    groupRoleDialogNameLabel: 'Role name',
    groupRoleColorInvalid: 'Enter in "#RRGGBB" format',
    groupRoleColorNone: 'No colour',
    groupRolePermissionsLabel: 'Permissions',
    groupPermissionLabel: (permission) => switch (permission) {
      'manageRooms' => 'Manage rooms (create/delete)',
      'manageRoles' => 'Manage roles (create/edit/delete/assign)',
      'manageReadReceipts' => 'Toggle read receipts',
      'manageJoinRequests' => 'Approve/decline join requests',
      'createInvite' => 'Create invite links',
      'manageBots' => 'Manage bots',
      'managePermissions' => 'Manage permissions (edit role permissions)',
      'moderateMembers' => 'Time out members',
      'editProfileCard' => 'Edit the profile card',
      'playBgm' => 'Play background music in calls',
      'manageEmojis' => 'Create and manage emoji',
      'manageNotices' => 'Manage Notice Rooms',
      'postNotices' => 'Post in Notice Rooms',
      'manageBoards' => 'Manage Project Boards',
      _ => permission,
    },
    groupMenuEmojis: 'Emoji',
    emojiManageTitle: 'Manage emoji',
    emojiSlotsUsed: (used, limit) => '$used of $limit slots used',
    emojiAddButton: 'Add emoji',
    emojiPickImageButton: 'Choose an image',
    emojiNameLabel: 'Name',
    emojiSectionGroup: 'This plaza',
    emojiSectionStandard: 'Standard',
    emojiSectionRecent: 'Recently used',
    emojiGroupNames: [
      'Smileys & emotion',
      'People & body',
      'Animals & nature',
      'Food & drink',
      'Travel & places',
      'Activities',
      'Objects',
      'Symbols',
      'Flags',
    ],
    emojiSearchHint: 'Search emoji',
    emojiPickerEmpty: 'No matching emoji',
    emojiNameHelp: '2–32 characters. Write :name: in a message',
    emojiRenameTitle: 'Rename',
    emojiDeleteConfirm: (name) =>
        'Delete :$name:? Past messages are not affected',
    emojiEmpty: 'No emoji yet',
    emojiErrorFull:
        'The emoji slots are full. Slots increase when a member has Kiwami',
    emojiErrorDuplicate: 'An emoji with that name already exists',
    emojiErrorNoPermission: 'You do not have permission to manage emoji',
    emojiErrorGeneric: 'Could not save the emoji',
    emojiSaveButton: 'Save',
    emojiCancelButton: 'Cancel',
    emojiDeleteButton: 'Delete',
    emojiPickerTabLabel: 'This square’s emoji',
    emojiCropTitle: 'Choose the area for the emoji',
    emojiCropHint: 'Drag to move; pinch (mouse wheel on a computer) to resize',
    emojiCropChangeImage: 'Change image',
    emojiCropConfirm: 'Done',
    emojiErrorUnavailable:
        'Emoji are not available until the server update is finished',
    emojiNameInvalid: 'Letters, digits and _ only (2+ characters)',
    groupRoleEveryoneNote:
        'This role applies to everyone automatically. It cannot be deleted or renamed',
    callVideoFailed:
        'Could not turn the video on. Check that the camera is not in use by another app and that it is allowed',
    callBgmTitle: 'Background music',
    callBgmAdd: 'Add a track',
    callBgmEmpty:
        'No tracks yet. Use “Add a track” to save one on this device (it is never sent to a server)',
    callBgmOtherPlaying: (title) =>
        '“$title” is playing. Playing yours will replace it',
    callBgmVolume: 'Volume',
    callBgmStop: 'Stop',
    callBgmRemove: 'Remove',
    callBgmAddFailed: 'Could not add the track',
    callBgmSelectedCount: (count) => '$count selected',
    callBgmSelectAll: 'Select all',
    callBgmClearSelection: 'Clear selection',
    callBgmDeleteSelected: 'Delete the selected tracks',
    callBgmDisc: (number) => 'Disc $number',
    callBgmTabAlbums: 'Albums',
    callBgmTabArtists: 'Artists',
    callBgmRewind10: 'Back 10 seconds',
    callBgmForward10: 'Forward 10 seconds',
    callBgmVolumeDown: 'Volume down',
    callBgmVolumeUp: 'Volume up',
    callScreenShare: 'Share your screen',
    callScreenShareStop: 'Stop sharing',
    callScreenDeliveryFailed: 'Your screen is not reaching the other person',
    callScreenShareLinuxNote:
        'On Linux, everything playing through your speakers is sent (you cannot choose an app). It includes the other people’s voices, so headphones are recommended.',
    callScreenShareLinuxNoMonitor:
        'In Linux browsers, sound from other apps cannot be sent. If you share a tab, that tab’s sound can be sent. Sending other apps’ sound is planned for the Linux app version.',
    callScreenShareAndroidAudioNote:
        'Your device’s sound is mixed into your voice. Apps that do not allow audio capture, such as Spotify, cannot be shared.',
    callScreenDeliveryRetry: 'Try again',
    callScreenShareChange: 'Change what you share',
    callScreenShareQuality: 'Stream quality',
    callScreenShareFps: 'Frame rate',
    callScreenShareResolution: 'Resolution',
    callScreenShareAudio: 'Share audio',
    callScreenShareKiwami: 'Kiwami',
    callScreenShareKiwamiOnly:
        'High quality (1080p or higher, 60 FPS) is available with the Kiwami plan.',
    callScreenShareNoAudio:
        'Couldn’t capture audio. In the share picker, choose a tab and tick “Also share tab audio” (on Linux only tabs support audio). Only the video is shared.',
    callScreenShareAudioHint:
        'Audio can be shared from a tab (and from the entire screen on Windows).',
    callScreenShareAudioOnly: 'Share audio only (no video)',
    callScreenShareMuteMic: 'Mute my microphone while sharing',
    callScreenShareVolume: 'Shared audio volume',
    callScreenShareHint: 'With many people, a lower quality is more stable.',
    callScreenShareYourScreen: 'Your screen',
    callScreenSharingNow: 'You are sharing your screen',
    callScreenPreviewLiveTooltip:
        'Show live (heavy when sharing the whole screen)',
    callScreenPreviewStillTooltip:
        'Back to a still image (updates every second)',
    callMicUnavailableLabel: 'Microphone unavailable',
    callMicUnavailableBanner:
        'Another app is using the microphone, so others cannot hear you. End the call in that app',
    callMicBusyAtJoinBanner:
        'Another app may be using the microphone. If others cannot hear you, end the call in that app',
    callVolume: 'Volume',
    callScreenShareReceiving: 'Receiving the shared screen…',
    callScreenShareReceiveFailed:
        'Could not receive the shared screen. Ask them to start sharing again.',
    settingsMicDenoiseTitle: 'Call noise suppression',
    settingsMicDenoiseDescription:
        'Reduces background noise from your microphone (keyboards, fans, TV) using AI. Your audio never leaves your device. Takes effect from your next call. Browser version only.',
    callIncomingVoice: 'Incoming voice call',
    callIncomingVideo: 'Incoming video call',
    callBgmTabFavorites: 'Favourites',
    callBgmFavoriteAdd: 'Add to favourites',
    callBgmFavoriteRemove: 'Remove from favourites',
    callBgmFavoritesEmpty:
        'No favourites yet. Tap the star on a track to add it here.',
    callBgmFavoriteSelected: 'Add the selected tracks to favourites',
    callBgmUnfavoriteSelected: 'Remove the selected tracks from favourites',
    callBgmUnknownArtist: 'Unknown artist',
    callBgmArtistPhotoSet: 'Set an artist photo',
    callBgmArtistPhotoChange: 'Change photo',
    callBgmArtistPhotoRemove: 'Remove photo',
    callBgmAddFolder: 'Add a directory',
    callBgmImporting: (done, total) => 'Adding $done / $total',
    callBgmNoAudioInFolder: 'No audio files were found in that directory',
    callBgmNothingPlaying: 'Pick a track to play it here',
    callBgmTotalDuration: (time) => 'Total $time',
    callBgmPrevious: 'Previous',
    callBgmNext: 'Next',
    callBgmPause: 'Pause',
    callBgmResume: 'Play',
    callBgmAllTracks: 'All tracks',
    callBgmAlbumNameHint: 'Album name',
    callBgmSearchHint: 'Search by title or artist',
    callBgmSearchNoResults: 'No matching tracks',
    callBgmSearchClear: 'Clear search',
    callBgmRename: 'Rename',
    callBgmDeleteAlbum: 'Delete the album (tracks are kept)',
    callBgmNoAlbum: 'No album',
    callBgmPlayAll: 'Play all',
    callBgmOrderInOrder: 'In order (repeat the album)',
    callBgmOrderNextAlbum: 'In order (then the next album)',
    callBgmOrderShuffle: 'Shuffle',
    callBgmOrderRepeatOne: 'Repeat one',
    callBgmHeadphones:
        'You hear the background music too. On speakers your microphone picks it up and it echoes, so headphones are recommended',
    callBgmTrackCount: (count) => count == 1 ? '1 track' : '$count tracks',
    callBgmResumeLast: (title, position) =>
        'Continue where you left off: $title (from $position)',
    callBgmBack: 'Back',
    callBgmAlbumEmpty:
        'No tracks yet. Use “Add a track” to add one to this album',
    callBgmCreate: 'Create',
    callBgmTabPlaylists: 'Playlists',
    callBgmNewPlaylist: 'Create a playlist',
    callBgmPlaylistNameHint: 'Playlist name',
    callBgmDeletePlaylist: 'Delete playlist (tracks are kept)',
    callBgmPlaylistEmpty: 'No tracks. Select tracks and use “Add to playlist”',
    callBgmPlaylistsNone: 'No playlists yet. Use “Create a playlist”',
    callBgmAddToPlaylist: 'Add to playlist',
    callBgmRemoveFromPlaylist: 'Remove from playlist',
    callSoundboardAdd: 'Add a sound',
    callSoundboardEmpty:
        'No sounds yet. Add one and you can use it in any of your conversations; everyone in the conversation where you add it can use it too',
    callSoundboardAddFailed: 'Couldn’t add the sound effect',
    callSoundboardTooLarge: 'Sound effects can be up to 2 MB',
    callSoundboardFull:
        'You can add up to 5 sounds on the free plan, or 10 with Premium',
    callSoundboardMine: 'My sounds',
    callSoundboardShared: 'Sounds in this conversation',
    callSoundboardVolume: 'Volume',
    callSoundboardSearchHint: 'Search',
    callSoundboardUploadTitle: 'Upload a sound',
    callSoundboardEditTitle: 'Edit sound',
    callSoundboardFile: 'File',
    callSoundboardChooseFile: 'Choose a file',
    callSoundboardBrowse: 'Browse',
    callSoundboardName: 'Sound name',
    callSoundboardNameHint: 'Sound name',
    callSoundboardCancel: 'Cancel',
    callSoundboardUpload: 'Upload',
    callSoundboardSave: 'Save',
    callSoundboardNoResults: 'No sounds found',
    groupRoleDeleteConfirmTitle: 'Delete this role?',
    groupRoleDeleteConfirmButton: 'Delete',
    groupRoleNoneLabel: 'No role',
    groupRolePickerTitle: 'Select a role',
    groupRoleMembersLabel: 'Members',
    groupRoleAssignAllLabel: 'Assign to everyone',
    groupRoleJoinLabel: 'Give this role to people when they join',
    groupRolePriorityTitle: 'Role priority',
    groupRolePriorityHint:
        'Roles higher up take priority for the display name colour',
    groupRoomRolePriorityMenuItem: 'Set this room\'s colour priority',
    groupRoomRolePriorityResetButton: 'Reset to plaza default',
    groupRoomPostOverrideMenuItem: 'Set who can send messages in this room',
    groupRoomPostOverrideTitle: 'Sending permissions',
    groupRoomPostOverrideHint:
        'Allow or deny sending messages in this room for each role. If both apply, allow wins. The plaza owner can always send.',
    groupRoomPostOverrideInherit: 'Not set',
    groupRoomPostOverrideAllow: 'Allow',
    groupRoomPostOverrideDeny: 'Deny',
    groupRoomPostDenied: 'Your role can\'t send messages in this room',
    groupMenuEnableMultipleRooms: 'Turn on rooms',
    dmMenuEnableMultipleRooms: 'Enable multiple rooms',
    groupSettingsDefaultMuteLabel: 'Mute',
    groupSettingsDefaultMuteHint:
        'Rooms can override this individually with "This room\'s own settings"',
    readReceiptsCountOnlyLabel: 'Show only the number of readers',
    readReceiptsCountOnlyHint:
        'Hides who has read a message and shows only how many people have',
    groupRoomReadReceiptsCountOnly: 'Show only the number of readers',
    groupRoomReadReceiptsShowNames: 'Show who has read',
    groupSettingsDefaultReadReceiptsLabel: 'Read receipts',
    groupSettingsDefaultReadReceiptsHint:
        'Rooms can override this individually with "This room\'s own settings"',
    groupSettingsHistoryVisibleLabel: 'Show earlier messages to new members',
    groupSettingsHistoryVisibleHint:
        'While off, people who newly join only see messages sent after they joined (attachments included; albums, notes, calendar and polls are not affected). Rooms can override this individually with "This room\'s own settings"',
    groupRoomHistoryVisibleShow: 'Show earlier messages to new members',
    groupRoomHistoryVisibleHide: 'Hide earlier messages from new members',
    webhookMenuLabel: 'Bots',
    webhookTitle: 'Bots',
    webhookDescription:
        'POST to the URL to post into the chosen room as a BOT. Anyone with the URL can post, so do not share it.',
    webhookEmpty: 'No bots yet',
    webhookCreateButton: 'Create bot',
    webhookNameLabel: 'Name (shown as the BOT name)',
    webhookRoomLabel: 'Room to post into',
    webhookCreateConfirm: 'Create',
    webhookCreatedTitle: 'Bot created',
    webhookUrlOnceWarning:
        'This URL is shown only once. Copy and store it now.',
    webhookCopyUrl: 'Copy URL',
    webhookCopied: 'Copied',
    webhookCurlLabel: 'Example (curl)',
    webhookDeleteTitle: 'Delete this bot?',
    webhookDeleteBody: 'Once deleted, nothing can be posted through this URL.',
    webhookDeleteConfirm: 'Delete',
    webhookLastUsed: (when) => 'Last used: $when',
    webhookNeverUsed: 'Never used',
    webhookCreateFailed: 'Could not create the bot',
    botCreate: 'Create connection',
    botNameLabel: 'Bot name (display name)',
    botCreatedTitle: 'Token',
    botTokenOnceWarning:
        'This token is shown only once. Copy it and keep it safe now.',
    botCopyToken: 'Copy token',
    botCopied: 'Copied',
    botRotate: 'Reissue token',
    botDelete: 'Delete',
    botDeleteTitle: 'Delete this bot?',
    botDeleteBody:
        'The bot will be removed from every plaza it was added to, and its token will stop working.',
    botFailed: 'That did not work',
    botUsageTitle: 'How to use it with your AI agent',
    botUsageStep1:
        '1. Copy the token and save it.\nYou cannot see it again once this screen is closed.',
    botUsageStep2:
        '2. Open a terminal and run this command. Your token is already filled in. Node.js is required.',
    botUsageStep3:
        '3. Ask your AI agent: “Check my new DaiDai messages and reply to the ones that need it.”',
    botUsageAdvanced: 'Calling the API directly',
    botUsageMore: 'Details',
    botApiLabel: 'Usage (curl)',
    chatBotAddedNotice: (name) =>
        'Bot “$name” was added. It can read messages from now on',
    chatBotRemovedNotice: (name) => 'Bot “$name” was removed',
    assistantTitle: 'AI agent integration',
    aiBadgeLabel: 'AI',
    assistantDescription:
        'Lets your own AI agent (such as Claude Code) read and reply to messages in every plaza and duo you belong to. No per-conversation setup or consent from others is needed.\n• It can read what you can see on screen, including earlier history (except messages you hid and duos with people you blocked).\n• Replies are posted under your name in that conversation with an “AI” label, and your icon carries a small “AI” mark, so they are distinct from human messages. You are not notified of them.\n• You can create up to 5 tokens. A token is shown only once, right after it is created or reissued.\n• Other people’s messages are sent to the AI provider you choose. Please keep that in mind.',
    assistantCreate: 'Create connection',
    groupRoomCustomSettingsLabel: "This room's own settings",
    groupRoomCustomSettingsHint:
        'When on, this room\'s notification, read receipts, role priority and earlier-message visibility settings take priority over the plaza defaults',
    dmMenuOpenSettings: 'DM settings',
    dmSettingsTooltip: 'Direct message settings',
    roomModeToggleLockedHint:
        'You can turn this off once only one room remains',
    profileCardPickerLabel: 'Profile card to use',
    profileCardPickerStandardOption: 'Standard',
    profileCardPickerStandardOptionWithName: (name) => '$name (Standard)',
    settingsProfileCardAssignmentTitle: 'Profile card per conversation',
    settingsProfileCardAssignmentHint:
        'Only conversations using a non-standard card are shown here. Tap + to set one up.',
    settingsProfileCardAssignmentEmpty:
        'No conversations are using a non-standard card yet',
    conversationProfileCardMenuLabel: 'My profile card',
    dmPartnerProfileCardMenuLabel: 'Their profile card',
    workshopConversationCardAddDialogTitle:
        'Choose a conversation to set a card for',
    workshopConversationCardAddEmpty: 'No conversations available to set',
    workshopConversationCardSearchHint: 'Search by name',
    groupSettingsTooltip: 'Plaza settings',
    groupTransferOwnershipMenuItem: 'Transfer ownership',
    groupTransferOwnershipConfirmTitle: 'Transfer ownership?',
    groupTransferOwnershipConfirmMessage:
        'You will need to be given ownership again to become the owner once more.',
    groupTransferOwnershipConfirmButton: 'Transfer',
    groupProfileCardNameLabel: 'Plaza name',
    groupProfileCardDescriptionLabel: 'Status',
    groupMemberListTitle: 'Members',
    groupMemberListPendingSection: 'Join requests',
    joinRequestBannerLabel: (count) => count == 1
        ? '1 join request is waiting'
        : '$count join requests are waiting',
    groupMemberListMembersSection: 'Members',
    groupInviteDialogTitle: 'Invite link',
    groupInviteDialogDescription:
        'Anyone who opens this link can request to join this plaza, '
        'subject to approval by the owner.',
    groupLeaveConfirmTitle: 'Leave this plaza?',
    groupLeaveConfirmMessage:
        "You won't be able to see this plaza's messages after leaving.",
    groupLeaveButton: 'Leave',
    groupLeaveOwnerError: 'The owner cannot leave',
    groupDeleteMenuLabel: 'Delete plaza',
    groupDeleteConfirmTitle: 'Delete this plaza?',
    groupDeleteConfirmMessage:
        'All rooms, messages, and roles will be permanently lost and this '
        'cannot be undone. Every member will lose access to this plaza. '
        'Only the owner can do this.',
    groupDeleteButton: 'Delete',
    groupJoinScreenTitle: 'Join plaza',
    groupJoinInvalid: 'This invite link is invalid',
    groupJoinAlreadyMember: "You're already a member of this plaza",
    groupJoinPending:
        'Join request already sent. Waiting for the owner’s approval.',
    groupJoinDeclined:
        'Your request to join was not approved. You can delete this chat.',
    groupJoinDeclinedSubtitle: 'Not approved',
    groupJoinDismissButton: 'Delete',
    groupJoinDescriptionTemplate: (groupName) =>
        'Request to join "$groupName"? '
        'You can join once the owner approves.',
    groupJoinNoApprovalDescriptionTemplate: (groupName) =>
        'Join "$groupName"? No approval is needed — you can join right away.',
    groupJoinRequestButton: 'Request to join',
    groupJoinNowButton: 'Join',
    groupSettingsRequiresApprovalLabel: 'Require approval to join',
    groupSettingsRequiresApprovalHint:
        'When off, anyone with the invite link can join right away',
    groupJoinRequestSent:
        'Join request sent. Waiting for the owner’s approval.',
    groupJoinOpenGroup: 'Open plaza',
    groupJoinRetry: 'Retry',
    settingsDeleteAccountConfirmTitle: 'Delete your account?',
    settingsDeleteAccountGraceOption: 'Delete after 30 days',
    settingsDeleteAccountGraceOptionSubtitle:
        'Undo by logging back in within 30 days',
    settingsDeleteAccountImmediate: 'Delete immediately',
    settingsDeleteAccountImmediateOptionSubtitle:
        'This action cannot be undone',
    settingsDeleteAccountCancelButton: 'Cancel',
    accountDeleteOwnerGuardTitle: 'Transfer ownership first',
    accountDeleteOwnerGuardMessage:
        'You are the owner of the plazas below. Please transfer ownership '
        'to another member of each one before deleting your account.',
    accountDeleteOwnerGuardCleared:
        'Ownership transferred for all plazas. You can continue.',
    accountDeleteOwnerGuardContinue: 'Continue',
    accountRestoreTitle: 'Restore your account?',
    accountRestoreMessage: (remainingDays) =>
        'All your data will be permanently deleted from our servers in '
        '$remainingDays day(s).',
    accountRestoreButton: 'Restore account',
    accountRestoreSignOutButton: 'Sign out',
    accountSuspendedTitle: 'Your account has been suspended',
    accountSuspendedMessage: 'This account has been suspended by the operator.',
    accountSuspendedSignOutButton: 'Sign out',
    authLoadErrorTitle: 'Failed to load',
    authLoadErrorMessage:
        'Failed to load your account data. Please check your connection and try again.',
    authLoadErrorRetryButton: 'Retry',
    authLoadErrorSignOutButton: 'Sign out',
    chatAccountDeletedNotice: (label) => '$label deleted their account.',
    chatAccountDeletedDeleteConversationPrompt: 'Delete this conversation?',
    chatAccountDeletedYesButton: 'Yes',
    chatAccountDeletedNoButton: 'No',
    chatAccountDeletedConfirmTitle: 'Are you sure?',
    chatAccountDeletedConfirmButton: 'Delete',
    chatNoMoreHistory: 'No more history',
    roomListAddDialogTitle: (term) => 'Add $term',
    roomListAddButton: 'Add',
    roomListDeleteConfirmTitle: (term) => 'Delete this $term?',
    roomListDeleteConfirmButton: 'Delete',
    roomRenameLabel: (term) => 'Rename $term',
    roomMenuDeleteLabel: (term) => 'Delete $term',
    roomDeleteLastRoomError: 'The last remaining room cannot be deleted.',
    roomFeatureDisableLabel: (term) => 'Remove $term feature',
    roomFeatureEnableLabel: (term) => 'Restore $term feature',
    dmMenuDeleteConversation: (term) => 'Delete $term',
    chatAddToAlbumAction: 'Add to album',
    albumButtonTooltip: 'Album',
    albumListTitle: 'Album',
    albumListEmptyMessage: 'No albums yet',
    albumCreateButtonLabel: 'New album',
    albumCreateDialogTitle: 'Create album',
    albumNameFieldHint: 'Album name',
    albumDeleteAction: 'Delete album',
    albumDeleteConfirmTitle: 'Delete this album?',
    albumDeleteConfirmMessage:
        'All images and videos in this album will also be deleted. This cannot be undone.',
    albumItemCountLabel: (count) => '$count items',
    albumRemoveItemAction: 'Remove from album',
    albumRemoveItemConfirmTitle: 'Remove from this album?',
    albumRemoveItemConfirmMessage: 'This cannot be undone.',
    albumPickerTitle: 'Add to album',
    albumPickerCreateNewOption: 'Create new album',
    albumAddedSnackbarMessage: 'Added to album',
    albumAddFailedSnackbarMessage: 'Failed to add to album',
    albumAddSourceDeviceLabel: 'From device',
    albumAddSourceMessageLabel: 'From messages',
    albumMessagePickerTitle: 'Choose from messages',
    albumMessagePickerEmptyMessage: 'No image or video messages yet',
    commonCreate: 'Create',
    calendarFullScreenTitle: 'Calendar',
    calendarPopupEmptyMessage: 'No upcoming events',
    calendarOpenMonthTooltip: 'Open month view',
    calendarTodayButton: 'Today',
    calendarCreateDialogTitle: 'Create event',
    calendarEditDialogTitle: 'Edit event',
    calendarTitleFieldHint: 'Title',
    calendarDescriptionFieldHint: 'Description (optional)',
    calendarLocationFieldHint: 'Location (optional)',
    calendarAllDayLabel: 'All day',
    calendarStartLabel: 'Start',
    calendarEndLabel: 'End',
    calendarDeleteAction: 'Delete event',
    calendarDeleteConfirmTitle: 'Delete this event?',
    calendarDeleteConfirmMessage: 'This cannot be undone.',
    calendarRsvpSectionTitle: 'Attendance',
    calendarRsvpStatusAttending: 'Attending',
    calendarRsvpStatusNotAttending: 'Not attending',
    calendarRsvpStatusLate: 'Running late',
    calendarRsvpStatusUndecided: 'Undecided',
    calendarRsvpStatusNoResponse: 'No response',
    calendarRsvpNoteFieldHint: 'Note (optional)',
    calendarRsvpMySectionTitle: 'Your response',
    calendarRsvpSaveButton: 'Save response',
    calendarEventCreatedMessageLabel: 'New event added',
    calendarEventCreatedMessageConfirmAction: 'View',
    noticeTargetDeletedLabel: 'Deleted',
    calendarTaskBannerLabel: (title) => 'RSVP needed for "$title"',
    calendarRsvpEnabledLabel: 'Ask for attendance confirmation',
    calendarRsvpPerDayLabel: 'Confirm attendance per day',
    calendarRsvpDeadlineLabel: 'Response deadline',
    calendarRsvpDeadlineNoneLabel: 'No deadline',
    calendarRsvpDeadlinePassedLabel: ' (expired)',
    calendarRsvpDeadlinePassedNotice:
        'The response deadline has passed. You can no longer respond.',
    calendarSyncStatusPendingLabel: 'Syncing soon',
    calendarSyncStatusSyncedLabel: 'Synced to Google Calendar',
    calendarSyncStatusFailedLabel: 'Sync failed',
    calendarSyncStatusSkippedLabel: 'Not connected',
    calendarSyncOptInDialogTitle: 'Sync with Google Calendar?',
    calendarSyncOptInDialogMessage:
        'Events you add here (title, time, location, description) will be added to your Google Calendar. You can change this anytime in settings.',
    calendarSyncOptInAcceptButton: 'Sync',
    calendarSyncOptInDeclineButton: 'Not now',
    settingsGoogleCalendarSyncSectionTitle: 'Integrations',
    settingsGoogleCalendarSyncLabel: 'Google Calendar sync',
    settingsGoogleCalendarSyncDisconnectAction: 'Disconnect',
    settingsGoogleCalendarSyncDisconnectConfirmTitle: 'Disconnect?',
    settingsGoogleCalendarSyncDisconnectConfirmMessage:
        'Events you add in DaiDai will no longer be added to Google Calendar. To revoke DaiDai\'s access on Google\'s side, use your Google Account settings.',
    calendarSyncSetupIncompleteError:
        "Google Calendar sync isn't set up yet. Please check back later.",
    calendarSearchTooltip: 'Search',
    calendarSearchHint: 'Search events',
    calendarSearchEmptyLabel: 'No results found',
    calendarMoreEventsLabel: (count) => '+$count more',
    calendarCategorySettingsTooltip: 'Manage categories',
    calendarCategoryListTitle: 'Event categories',
    calendarWeekStartLabel: 'Week starts on',
    calendarEndBeforeStartError: 'The end must not be before the start',
    calendarWeekStartSunday: 'Sunday',
    calendarWeekStartMonday: 'Monday',
    calendarSystemLabel: 'Calendar',
    calendarSystemFollowGlobal: 'Default',
    calendarSystemGregorian: 'Gregorian',
    calendarSystemJapanese: 'Japanese era',
    calendarSystemNote:
        'The calendar only changes how dates look on your screen. Other people’s screens and event dates are not affected.',
    holidayKindPublic: 'Public holiday',
    holidayKindObservance: 'Observance',
    holidayKindReligious: 'Religious holiday',
    holidaySettingsTitle: 'Holidays and observances',
    holidayRegionJapan: 'Holidays in Japan',
    holidayObservancesLabel: 'Observances (worldwide events)',
    holidayReligionChristian: 'Christian holidays',
    holidayReligionBuddhist: 'Buddhist holidays',
    calendarSettingsFolderTitle: 'Calendar',
    calendarSettingsDefaultNote:
        'These settings are the default for every calendar. You can also change them for each chat.',
    calendarSettingsThisChatTitle: 'Settings for this chat',
    calendarCategoryListEmpty: 'No categories yet',
    calendarCategoryCreateDialogTitle: 'Add category',
    calendarCategoryEditDialogTitle: 'Edit category',
    calendarCategoryDialogNameLabel: 'Category name',
    calendarCategoryColorInvalid: 'Enter in "#RRGGBB" format',
    calendarCategoryDeleteConfirmTitle: 'Delete this category?',
    calendarCategoryDeleteConfirmButton: 'Delete',
    calendarCategoryNoneLabel: 'No category',
    calendarCategoryPickerLabel: 'Category',
    calendarAddChoiceDialogTitle: 'How would you like to add this?',
    calendarAddChoiceEventOption: 'Add event',
    calendarAddChoiceEventSubtitle: 'Add an event with a fixed date and time',
    calendarAddChoiceCoordinationOption: 'Coordinate schedules',
    calendarAddChoiceCoordinationSubtitle:
        'Propose dates and collect availability',
    scheduleCoordinationCreateDialogTitle: 'Create scheduling poll',
    scheduleCoordinationAddCandidateButton: 'Add candidate date',
    scheduleCoordinationCandidatePickerTitle: 'Select candidate dates',
    scheduleCoordinationCandidateCountLabel: (count) =>
        '$count candidate${count == 1 ? '' : 's'}',
    scheduleCoordinationVoteYes: '○',
    scheduleCoordinationVoteMaybe: '△',
    scheduleCoordinationVoteNo: '×',
    scheduleCoordinationCandidatesSectionTitle: 'Candidates',
    scheduleCoordinationCreatedMessageLabel: 'New scheduling poll started',
    scheduleCoordinationCreatedMessageConfirmAction: 'Respond',
    scheduleCoordinationTaskBannerLabel: (title) =>
        'Response needed for "$title"',
    scheduleCoordinationFinalizeAction: 'Finalise this date',
    scheduleCoordinationFinalizeConfirmTitle: 'Finalise this date?',
    scheduleCoordinationFinalizeConfirmMessage:
        'This will create a regular event on the selected date.',
    scheduleCoordinationFinalizedLabel: (dateLabel) => 'Finalised: $dateLabel',
    scheduleCoordinationOpenEventAction: 'Open event',
    scheduleCoordinationDeleteAction: 'Delete scheduling poll',
    scheduleCoordinationDeleteConfirmTitle: 'Delete this scheduling poll?',
    pollCreateDialogTitle: 'Create poll',
    pollQuestionFieldHint: 'Enter your question',
    pollOptionFieldHint: 'Enter an option',
    pollModeOptionsLabel: 'Options',
    pollModeMaruBatsuLabel: 'Two-choice',
    pollAddOptionButton: 'Add option',
    pollSetDeadlineCheckboxLabel: 'Set a deadline',
    pollAllowMultipleChoicesCheckboxLabel: 'Allow multiple choices',
    pollAnonymousCheckboxLabel: 'Anonymous poll',
    pollAllowAddingOptionsCheckboxLabel: 'Allow others to add options',
    pollMinimumOptionsError: 'Please enter at least 2 options',
    pollCreatedMessageLabel: 'New poll started',
    pollCreatedMessageConfirmAction: 'Vote',
    pollTaskBannerLabel: (title) => 'Poll "$title" needs your response',
    taskBannerHideConfirmTitle: 'Hide from banner?',
    taskBannerHideConfirmMessage:
        'This only applies to your view. It stays visible to other participants and nothing is deleted.',
    taskBannerHideAction: 'Hide',
    pollVoteButton: 'Vote',
    pollChangeVoteButton: 'Change vote',
    pollAnonymousNotice: 'This is an anonymous poll — voters are not shown.',
    pollDeleteAction: 'Delete poll',
    pollDeleteConfirmTitle: 'Delete this poll?',
    pollListTitle: 'Polls',
    pollListEmptyMessage: 'No polls yet',
    pollResponseCountLabel: (count) => '$count responses',
    pollClosedBadgeLabel: 'Closed',
    pollSingleChoiceHint: 'Choose one',
    pollMultipleChoiceHint: 'You can choose more than one',
    pollRemainingTimeLabel: (d) => d.inDays >= 1
        ? '${d.inDays}d left'
        : d.inHours >= 1
        ? '${d.inHours}h left'
        : '${d.inMinutes < 1 ? 1 : d.inMinutes}min left',
    noteCreatedMessageLabel: 'New note created',
    noteCreatedMessageOpenAction: 'Open',
    noteListTitle: 'Notes',
    noteListEmptyMessage: 'No notes yet',
    noteUntitledLabel: 'Untitled note',
    noteTitleFieldHint: 'Title',
    noteTypeMarkdownLabel: 'Markdown',
    noteTypeJamLabel: 'Jam',
    noteJamTextHint: 'Type here',
    noteDrawClearConfirm:
        'This erases all drawn lines as well as every sticky note and text box. Continue?',
    noteDrawClearStrokesConfirm:
        'This erases the drawn lines only. Sticky notes and text boxes stay. Continue?',
    noteDrawClearConfirmButton: 'Erase',
    noteDrawNothingToExport: 'Nothing drawn yet',
    noteDrawColorHint: '#RRGGBB',
    noteDownloadFailed: 'Download failed',
    noteDownloadDefaultName: 'note',
    noteDeleteAction: 'Delete note',
    noteDeleteConfirmTitle: 'Delete this note?',
    noteMenuHeading2: 'Heading 2',
    noteMenuHeading1: 'Heading 1',
    noteMenuBold: 'Bold',
    noteMenuStrikethrough: 'Strikethrough',
    noteMenuCode: 'Code',
    noteMenuLink: 'Link',
    noteMenuUndo: 'Undo',
    noteMenuRedo: 'Redo',
    noteMenuHeading3: 'Heading 3',
    noteMenuBulletedList: 'Bulleted list',
    noteMenuNumberedList: 'Numbered list',
    noteMenuQuote: 'Quote',
    noteMenuAttachment: 'Attachment',
    noteMenuImage: 'Image',
    noteMenuVideo: 'Video',
    noteMenuAudio: 'Audio',
    noteMenuFile: 'File',
    noteMenuEmbed: 'URL',
    noteMenuTable: 'Table',
    noteMenuDivider: 'Divider',
    noteMenuTableOfContents: 'Table of contents',
    noteSelectionCut: 'Cut',
    noteSelectionCopy: 'Copy',
    noteSelectionPaste: 'Paste',
    noteInsertTooltip: 'Insert',
    noteModeToReadLabel: 'Switch to reading mode',
    noteModeToEditLabel: 'Switch to editing mode',
    scheduledSendOptionSilent: 'Send without notifying',
    scheduledSendOptionSchedule: 'Schedule send',
    scheduledPickerHelp: 'Scheduled send time',
    scheduledChipLabel: (when) => 'Sends $when',
    scheduledListMenuLabel: (count) => 'Scheduled ($count)',
    scheduledListTitle: 'Scheduled messages',
    scheduledListEmpty: 'No scheduled messages',
    scheduledRescheduleAction: 'Change time',
    scheduledCancelAction: 'Cancel',
    scheduledCancelConfirm: 'Cancel this scheduled message?',
    scheduledFailedNotMember:
        'Not sent (you are no longer in this conversation)',
    scheduledFailedMissing: 'Not sent (conversation not found)',
    scheduledFailedInvalid: 'Not sent',
    scheduledLimitReached: (max) =>
        'You can schedule up to $max messages per room',
    scheduledTimeTooSoon: 'Choose a time at least one minute from now',
    deadlineInPastError: 'Choose a deadline in the future',
    scheduledAdded: 'Added to scheduled messages',
    scheduledAttachmentKind: 'Attachment',
    scheduledEditAction: 'Edit message',
    scheduledEditTitle: 'Edit scheduled message',
    scheduledEditHint: 'Message',
    scheduledEditEmpty: 'Add some text or an attachment',
    scheduledEditFailed: 'Could not save',
    noteSelectedPrefix: 'Selected',
    noteCharsUnit: 'characters',
    noteBlockMoveTooltip: 'Drag to move',
    noteEmbedUrlPromptTitle: 'Embed URL',
    noteEmbedUrlPromptHint: 'https://...',
    noteEmbedUrlPromptConfirm: 'Embed',
    noteTableOfContentsEmpty: 'No headings yet',
    settingsPasscodeLockToggleLabel: 'Passcode lock',
    settingsPasscodeLockDescription:
        'When enabled, you\'ll need to enter a passcode (or use biometrics) every time you launch the app.',
    settingsPasscodeBiometricToggleLabel: 'Unlock with biometrics',
    settingsPasscodeChangeButton: 'Change passcode',
    passcodeSetupTitle: 'Set a passcode',
    passcodeSetupEnterPrompt: 'Enter a 6-digit passcode',
    passcodeSetupConfirmPrompt: 'Enter it again to confirm',
    passcodeSetupMismatchError: 'Passcodes don\'t match',
    passcodeSetupConfirmButton: 'Set',
    passcodeCurrentPrompt: 'Enter your current passcode',
    passcodeIncorrectError: 'Incorrect passcode',
    passcodeLockScreenTitle: 'Enter passcode',
    passcodeLockScreenBiometricButton: 'Try biometrics again',
    passcodeLockScreenForgotButton: 'Forgot your passcode?',
    passcodeLockoutMessageTemplate: (seconds) =>
        'Please wait ($seconds sec remaining)',
    passcodeForgotDialogTitle: 'Forgot your passcode?',
    passcodeForgotDialogMessage:
        'Signing out will remove the passcode from this device. You can set a new one after signing in again.',
    passcodeForgotDialogConfirmButton: 'Sign out and reset',
    createGroupTitle: 'Create a plaza',
    createGroupNameLabel: 'Plaza name',
    createGroupNameRequiredError: 'Enter a plaza name',
    createGroupMultiRoomTitle: 'Create multiple text channels',
    customEmojiInsertButton: 'Add to message box',
    createGroupMultiRoomSubtitle:
        'When off, the plaza has just one text channel and no sidebar. All settings are in the hamburger menu (you can switch to multiple later).',
    createGroupNextButton: 'Next',
    createGroupMemberStepTitle:
        'Choose members from your friends. This is optional, and you can add people later',
    createGroupSearchLabel: 'Search by name',
    createGroupNoFriends:
        'You have no friends yet. You can create it now and add members later.',
    createGroupNoMatch: 'No matching friends found',
    createGroupFriendsLoadError: (error) =>
        'Could not load your friends: $error',
    createGroupSelectedCount: (count) =>
        '$count selected, ${count + 1} including you',
    genericErrorMessage: 'An error occurred',
    genericErrorTemplate: (error) => 'An error occurred: $error',
    notFoundSubtitle: 'The page you are looking for could not be found',
    notFoundBody:
        'Today we are holding a special exhibition of pages that do not exist.\n'
        'The page you were looking for could not be found.\n'
        'Please check the URL, or look through our permanent collection.',
    notFoundBackToTop: 'Back to DaiDai',
    notFoundContact: 'Contact us',
    signInFailedTemplate: (error) => 'Sign-in failed: $error',
    signInTagline: 'Tidy up. Stay safe. Make it yours.',
    signInWithGoogleButton: 'Sign in with Google',
    signInWithAppleButton: 'Sign in with Apple',
    authGateErrorTemplate: (error) => 'Error: $error',
    rhingSeedSetupAppBarTitle: 'Set your Rhing Seed',
    rhingSeedSetupIntro: 'Choose your own Rhing Seed.',
    rhingSeedSetupRules:
        'Only letters, digits, ".", "-" and "_" are allowed (case-insensitive).',
    rhingSeedSetupInvalidError:
        'Use 1–20 characters: letters, digits, ".", "-" and "_" only',
    rhingSeedSetupTakenError: 'This Rhing Seed is already taken',
    rhingSeedSetupAlreadyRegisteredError:
        'This account is already registered. Please sign out and sign in again.',
    rhingSeedSetupFailedTemplate: (error) => 'Registration failed: $error',
    rhingSeedSetupSubmitButton: 'Confirm',
    residenceSurveyAppBarTitle: 'Where you live',
    residenceSurveyIntro:
        'Tell us which prefecture of Japan you live in. If you live outside Japan, you can choose “Outside Japan”. It is used for messages to faraway people and future safety checks.',
    residenceSurveyPrivacyNote:
        'Your current location is never collected. Only you can see what you enter — not even your area is shown to others. You can change it anytime in Settings.',
    residenceSurveyLanguageLabel: 'Language',
    residenceSurveySearchHint: 'Search by prefecture name',
    residenceSurveyNoResults: 'No matching prefecture',
    residenceSurveyPrefectureLabel: 'Prefecture (optional)',
    residenceSurveyNotSelected: 'Not specified',
    residenceSurveyOutsideJapan: 'Outside Japan',
    residenceSurveySubmitButton: 'Confirm',
    residenceSurveySaveFailedTemplate: (error) => 'Failed to save: $error',
    settingsUsageGuide: 'User guide',
    guideListIntro: 'Choose a feature to read about.',
    guideListDebugNotice:
        'Debugging is not finished yet, so the guides cannot be relied on. For bugs or questions, please use "Contact us".',
    settingsContact: 'Contact us',
    guideArticleOpen: 'Read the article',
    tutorialStop: 'Stop',
    tutorialNext: 'Next',
    tutorialDoneTitle: 'All done!',
    tutorialDoneClose: 'Close',
    tutorialStepCounterTemplate: (step, total) => '$step / $total',
    settingsResidence: 'Residence',
    termsConsentAppBarTitle: 'Agree to the Terms and Privacy Policy',
    termsConsentIntro: 'Please review the following and agree to continue.',
    termsConsentTermsLink: 'Terms of Service',
    termsConsentPrivacyLink: 'Privacy Policy',
    termsConsentDisclaimerLink: 'Disclaimer',
    termsConsentCheckbox: 'I agree to the above',
    termsConsentContinueButton: 'Agree and continue',
    accountSuspendedRemainingDaysTemplate: (days) =>
        'about $days day${days == 1 ? '' : 's'}',
    accountSuspendedRemainingHoursTemplate: (hours) =>
        'about $hours hour${hours == 1 ? '' : 's'}',
    chatJumpNotFoundMessage: 'The original message could not be found',
    chatReturnToOriginalMessage: 'Back to the original message',
    chatNoMessagesYet: 'No messages yet',
    callSummaryStartedAtTemplate: (time, duration) => '$time · $duration',
    callDurationHoursMinutesTemplate: (hours, minutes) =>
        '${hours}h ${minutes}m',
    callDurationHoursTemplate: (hours) => '${hours}h',
    callDurationMinutesSecondsTemplate: (minutes, seconds) =>
        '${minutes}m ${seconds}s',
    callDurationMinutesTemplate: (minutes) => '${minutes}m',
    callDurationSecondsTemplate: (seconds) => '${seconds}s',
    callMissedLabel: 'Missed call',
    callCancelledLabel: 'Cancelled call',
    roomDefaultName: 'Main',
    talksEmptyDmTemplate: (dmTerm) =>
        'No $dmTerm conversations yet. Tap + above to add someone.',
    talksEmptyGroupTemplate: (plazaTerm) =>
        'No $plazaTerm yet. Tap + above to create one.',
    settingsHexColorFormatError: 'Enter a colour in "#RRGGBB" format',
    cameraNotFoundError: 'No camera was found',
    cameraStartFailedTemplate: (error) => 'Could not start the camera: $error',
    cameraSwitchFailedTemplate: (error) => 'Could not switch cameras: $error',
    cameraRetakeButton: 'Retake',
    cameraSendButton: 'Send',
    callStatusCalling: 'Calling…',
    callStatusConnecting: 'Connecting…',
    callStatusActive: 'In call',
    callStatusEnded: 'Call ended',
    callCalleeBusy: 'The other person is already on a call',
    urgentCallConfirmTitle: 'Make an urgent call?',
    urgentCallConfirmBody:
        'It will ring even if the other person’s device is in Do Not Disturb. This only works if they have allowed it in their device settings. Please use it only in an emergency.',
    urgentCallConfirmAction: 'Call urgently',
    switchCallConfirmTitle: 'Switch to another call?',
    switchCallConfirmBody:
        'This will end your current call and join this one. You can only be in one call at a time.',
    switchCallConfirmAction: 'Switch',
    settingsUrgentCallTitle: 'Ring urgent calls in Do Not Disturb',
    settingsUrgentCallDescription:
        'Only urgent calls, made by long-pressing the call button, ring in Do Not Disturb. This needs “Do Not Disturb access” in your device settings.',
    settingsUrgentCallAllowed: 'Allowed',
    settingsUrgentCallNotAllowed:
        'Not allowed. Allow it in your device settings',
    settingsUrgentCallOpenSettings: 'Open device settings',
    callConnectionUnstableEllipsis: 'Connection is unstable…',
    callConnectionUnstable: 'Connection is unstable',
    callEstablishing: 'Setting up the connection… please wait a few seconds',
    callEstablishingSlow: 'If it still won’t connect, leave and join again',
    callEstablishingGroup:
        'Connecting to the other participants… please wait a few seconds',
    callStatusEstablishing: 'Connecting…',
    callPeerConnecting: 'Connecting…',
    callFullMessageTemplate: (max) => 'This call is full (limit: $max)',
    callDeclineButton: 'Decline',
    callAnswerButton: 'Answer',
    groupCallWaitingForOthers: 'Waiting for others to join…',
    callReturnChip: 'In call – tap to return',
    workshopStandardCardHint:
        'The card selected with the round button at the top right becomes your standard card. It is used wherever no card is specified, such as friend requests and joining plazas.',
    mediaSkipForwardLabel: '+10s',
    mediaSkipBackwardLabel: '−10s',
    mediaVideoUnplayableNotice:
        'The picture of this video can\'t be played on this device. Heavy, high-quality videos such as 4K may not play. Try again a little later, or download it and open it in another app.',
    groupCallInProgressBannerLabel: (isVideo) => isVideo
        ? 'A video call is in progress. Tap to join'
        : 'A call is in progress. Tap to join',
    callPresenceNamesTwo: (a, b) => '$a & $b',
    callPresenceNamesMore: (a, others) => '$a and $others more',
    callPresenceChipLabel: 'In a call',
    roomsLoadFailed: 'Couldn’t load this',
    roomsLoadRetry: 'Reload',
    callPinWindow: 'Pin',
    callUnpinWindow: 'Unpin',
    groupProfileCardChangeImage: 'Change image',
    profileBirthdaySectionTitle: 'Birthday',
    profileAddBirthday: 'Add birthday',
    birthdayYearLabel: 'Year (optional)',
    birthdayMonthLabel: 'Month',
    birthdayDayLabel: 'Day',
    birthdayYearUnset: 'Not set',
    birthdayInvalidError: 'This date does not exist',
    workshopBirthdayFieldLabel: 'Birthday',
    workshopRhingSeedFieldLabel: 'Rhing Seed',
    workshopRhingSeedFieldShortLabel: 'Seed',
    settingsSeedSearchableTitle: 'Appear when adding friends by Rhing Seed',
    settingsSeedSearchableDescription:
        'When off, other residents can\'t find you by typing your Rhing Seed in "Add friends". Searching your chats isn\'t affected. Friend requests from your invite link and QR code still work.',
    workshopBirthdayNotRegisteredHint:
        'Add your birthday in the Profile library first',
    workshopFontLabel: 'Font design',
    workshopFontShortLabel: 'Design',
    workshopFontColorLabel: 'Font colour',
    workshopFontColorShortLabel: 'Colour',
    switchAccountsSection: 'Switch account',
    switchAccountsAdd: 'Add an account',
    switchAccountsAddHint:
        'Save another account and switch with one tap. Up to 3 accounts. A Premium feature.',
    switchAccountsCurrent: 'In use',
    switchAccountsRemove: 'Remove',
    switchAccountsRemoveTitle: 'Remove this account?',
    switchAccountsRemoveBody:
        'This clears the saved sign-in on this device. The account itself is not deleted. To use it again, sign in and add it again.',
    switchAccountsTrustTitle: 'Save accounts on this device?',
    switchAccountsTrustBody:
        'Saved accounts can be switched with one tap on this device. Do not save them on a shared device.',
    switchAccountsTrustConfirm: 'Save and add',
    switchAccountsLimit: 'You can save up to 3 accounts.',
    switchAccountsKiwamiBody: 'Adding accounts is a Premium feature.',
    switchAccountsKiwamiLapsed:
        'Your Premium plan has ended, so you can\'t switch accounts.',
    switchAccountsReloginNeeded:
        'Couldn\'t switch. Please sign in to this account again.',
    switchAccountsFailed: 'Couldn\'t switch account.',
    switchAccountsAdded: 'Account added.',
    switchAccountsAddFailed: 'Couldn\'t add the account.',
    switchAccountsAddingBanner: 'Sign in to the account you want to add.',
    switchAccountsSavedTitle: 'Continue with a saved account',
    switchAccountsCancelAdd: 'Cancel adding',
    switchAccountsLongPressHint:
        'Press and hold an account to remove it or log out',
    switchAccountsLogoutTitle: 'Log out of this account?',
    switchAccountsLogoutBody:
        'This removes the switching details saved on this device and switches to another saved account. The account itself is not deleted. To use it again, sign in and add it again.',
    switchAccountsLogout: 'Log out',
    switchAccountsSwitching: 'Switching…',
    switchAccountsCallNotEntered:
        'Couldn\'t join the call. It may have already ended.',
  );

  /// `MaterialApp.locale`（[Localizations]）から対訳セットを引く。Riverpodを
  /// 使えない/使いたくない画面（単体で出る404ページ等）向け（2026-10-13）。
  static Strings ofContext(BuildContext context) => of(
    AppLocale.fromLanguageCode(Localizations.localeOf(context).languageCode),
  );

  static Strings of(AppLocale locale) => switch (locale) {
    AppLocale.japanese => ja,
    AppLocale.britishEnglish => enGB,
    AppLocale.french => _stringsFr,
  };

  /// [FontDesign]値毎の表示ラベル。設定タブのフォントデザイン選択
  /// （`_FontDesignFolder`）と、蔵のフォントデザイン素材選択
  /// （`_FontDesignMaterialDialog`）の両方から共通で使う（2026-09-26、
  /// 元は設定タブ内のプライベートな`labelFor`関数として重複していたものを
  /// このメソッドに一本化した）。
  String fontDesignLabel(FontDesign value) => switch (value) {
    FontDesign.hannariMincho => fontDesignHannariMinchoLabel,
    FontDesign.kagurazaka => fontDesignKagurazakaLabel,
    FontDesign.kiwiMaru => fontDesignKiwiMaruLabel,
    FontDesign.shipporiMincho => fontDesignShipporiMinchoLabel,
    FontDesign.notoSansJp => fontDesignNotoSansJpLabel,
    FontDesign.notoSerifJp => fontDesignNotoSerifJpLabel,
    FontDesign.genShinGothic => fontDesignGenShinGothicLabel,
    FontDesign.genJyuuGothic => fontDesignGenJyuuGothicLabel,
    FontDesign.roundedMPlus => fontDesignRoundedMPlusLabel,
    FontDesign.gochikakutto851 => fontDesignGochikakutto851Label,
    FontDesign.makinas4Flat => fontDesignMakinas4FlatLabel,
    FontDesign.kurobaraCinderella => fontDesignKurobaraCinderellaLabel,
    FontDesign.pigmo01 => fontDesignPigmo01Label,
    FontDesign.keifont => fontDesignKeifontLabel,
    FontDesign.popRumCute => fontDesignPopRumCuteLabel,
    FontDesign.zenKakuGothicNew => fontDesignZenKakuGothicNewLabel,
    FontDesign.zenOldMincho => fontDesignZenOldMinchoLabel,
    FontDesign.zenMaruGothic => fontDesignZenMaruGothicLabel,
    FontDesign.kleeOne => fontDesignKleeOneLabel,
    FontDesign.yomogi => fontDesignYomogiLabel,
    FontDesign.kaiseiDecol => fontDesignKaiseiDecolLabel,
    FontDesign.bizUdpMincho => fontDesignBizUdpMinchoLabel,
    FontDesign.bizUdGothic => fontDesignBizUdGothicLabel,
    FontDesign.chikaraDzuyoku851 => fontDesignChikaraDzuyoku851Label,
    FontDesign.chikaraYowaku851 => fontDesignChikaraYowaku851Label,
  };
}

/// 現在の表示言語に対応する対訳セット。
final appStringsProvider = Provider<Strings>((ref) {
  return Strings.of(ref.watch(appLocaleProvider));
});
