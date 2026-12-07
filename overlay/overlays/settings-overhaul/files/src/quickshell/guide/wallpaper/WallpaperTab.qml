import QtQuick
import QtQuick.Layouts
import "../../"
import "../../reusables"

WallpaperTabState {
    id: wallpaperTabRoot
    deferredStages: 2

    property alias wpDirDropdown: wallpaperDirRow.wpDirDropdown
    property alias searchProviderDropdown: searchProviderRow.providerDropdown

    onVisibleChanged: {
        if (!visible && wpDirDropdown.isOpen) wpDirDropdown.closePopup();
        if (!visible && searchProviderDropdown.isOpen) searchProviderDropdown.closePopup();
    }

    GuideScrollView {
        rootObj: wallpaperTabRoot.rootObj

        WallpaperPreview { tab: wallpaperTabRoot }

        WallpaperDirRow { id: wallpaperDirRow; tab: wallpaperTabRoot }

        WallpaperSearchProviderRow { id: searchProviderRow; tab: wallpaperTabRoot }

        // cleanup: the picker layout is chosen on Wallpaper > Picker (same setting, more layouts)
        WallpaperCarouselSection { tab: wallpaperTabRoot }

        Loader {
            Layout.fillWidth: true
            active: wallpaperTabRoot.deferredStage >= 1
            sourceComponent: TransitionModeRow { tab: wallpaperTabRoot }
        }

        Loader {
            Layout.fillWidth: true
            active: wallpaperTabRoot.deferredStage >= 2
            sourceComponent: TransitionEffectsSection { tab: wallpaperTabRoot }
        }
    }
}
