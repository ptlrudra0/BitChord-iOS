import BitChordCore
import SwiftUI

// Ports the shelf composables of ui/screens/HomeScreen.kt: SectionHeader, RecentShelf (with its
// list / grid toggle), HeroShelf + HeroCard, Shelf + ShelfCard. Explore's mood pages reuse
// HomeShelfRow and BrowseSectionHeader, as Android reuses Shelf and SectionHeader.

/// `SectionHeader`: a shelf's heading and strapline, both in the app's language where known.
struct BrowseSectionHeader: View {
    let title: String
    var subtitle: String = ""
    /// Only Recents carries a trailing control (its layout toggle).
    var trailing: AnyView?

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                Text(ShelfLocalization.title(title))
                    .font(BrowseFont.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                let strapline = ShelfLocalization.subtitle(subtitle)
                if !strapline.trimmingCharacters(in: .whitespaces).isEmpty {
                    Text(strapline)
                        .font(BrowseFont.title)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let trailing { trailing }
        }
        .padding(.horizontal, BrowseMetrics.gutter)
        .padding(.vertical, 10)
    }
}

/// YouTube Music's Home filters. Tapping the selected category restores the full feed.
struct HomeChipRow: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let chips: [HomeChip]
    let selected: HomeChip?
    let onSelect: (HomeChip?) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(chips) { chip in
                    let active = selected == chip
                    Button {
                        Haptics.shared.play(.select)
                        onSelect(active ? nil : chip)
                    } label: {
                        Text(verbatim: chip.title)
                            .font(BrowseFont.label)
                            .lineLimit(1)
                            .foregroundStyle(active ? Color(.systemBackground) : Color.primary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Color.primary.opacity(active ? 1 : 0.1),
                                        in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(active ? .isSelected : [])
                }
            }
            .animation(reduceMotion || settings.reduceAnimation ? nil : .easeInOut(duration: 0.18), value: selected)
            .padding(.horizontal, BrowseMetrics.gutter)
        }
        .padding(.bottom, 10)
        .accessibilityIdentifier("home.categories")
    }
}

/// YouTube Music's Listen again picks, filled down each column in feed order.
/// A nil shelf reserves the same grid while Home loads.
struct SpeedDialShelf: View {
    @Environment(PlayerController.self) private var player
    let shelf: HomeShelf?
    let width: CGFloat
    let onOpen: (ShelfItem) -> Void
    let onMenu: (ShelfItem) -> Void

    private let gap: CGFloat = 8
    private let corner: CGFloat = 10

    var body: some View {
        // Leave a peek of the next column on phones. Wider layouts reveal more columns.
        let side = min(132, max(1, (width - BrowseMetrics.gutter) / 3.35 - gap))
        let rowCount = min(3, max(1, shelf?.items.count ?? 3))
        let rows = Array(repeating: GridItem(.fixed(side), spacing: gap), count: rowCount)
        VStack(alignment: .leading, spacing: 0) {
            if shelf == nil {
                SectionHeaderSkeleton()
            } else {
                BrowseSectionHeader(title: L10n.speedDial)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHGrid(rows: rows, spacing: gap) {
                    if let shelf {
                        let playing = PlayingMatch.shelf(shelf.items, current: player.currentSong)
                        ForEach(IndexedShelfItem.list(shelf.items)) { entry in
                            tile(entry.item, side: side, isCurrent: playing.contains(entry.index))
                                .cardGestures(item: entry.item, onOpen: onOpen, onMenu: onMenu)
                                .prefetchingCovers(after: entry.index, in: shelf.items, ahead: 6,
                                                   pixels: ArtworkSize.card) { [$0.thumbnailUrl] }
                        }
                    } else {
                        let columns = Int(ceil(width / (side + gap)))
                        ForEach(0..<(columns * rowCount), id: \.self) { _ in
                            ShimmerBlock(cornerRadius: corner)
                                .frame(width: side, height: side)
                        }
                    }
                }
                .padding(.horizontal, BrowseMetrics.gutter)
            }
            .frame(height: CGFloat(rowCount) * (side + gap) - gap)
            .scrollDisabled(shelf == nil)
        }
        .padding(.bottom, BrowseMetrics.shelfBottom)
        .accessibilityHidden(shelf == nil)
    }

    private func tile(_ item: ShelfItem, side: CGFloat, isCurrent: Bool) -> some View {
        CroppedArtwork(raw: item.thumbnailUrl, pixels: ArtworkSize.card, width: side, cornerRadius: corner)
            .overlay(alignment: .bottomLeading) {
                Text(item.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .padding(.horizontal, 7)
                    .padding(.top, 12)
                    .padding(.bottom, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(LinearGradient(colors: [.clear, .black.opacity(0.6), .black.opacity(0.82)],
                                               startPoint: .top, endPoint: .bottom))
            }
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .playingOverlay(isCurrent)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(item.title)
            .accessibilityValue(isCurrent ? L10n.nowPlaying : item.subtitle)
            .accessibilityAddTraits(.isButton)
    }
}

/// `Shelf`: a heading over a sideways row of square cards.
struct HomeShelfRow: View {
    @Environment(PlayerController.self) private var player
    let shelf: HomeShelf
    let onOpen: (ShelfItem) -> Void
    /// Nil where a card has nothing behind it to act on (Explore's mood pages).
    var onMenu: ((ShelfItem) -> Void)?

    var body: some View {
        let playing = PlayingMatch.shelf(shelf.items, current: player.currentSong)
        VStack(alignment: .leading, spacing: 0) {
            BrowseSectionHeader(title: shelf.title, subtitle: shelf.subtitle)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: BrowseMetrics.cardSpacing) {
                    ForEach(IndexedShelfItem.list(shelf.items)) { entry in
                        HomeShelfCard(item: entry.item, isCurrent: playing.contains(entry.index))
                            .cardGestures(item: entry.item, onOpen: onOpen, onMenu: onMenu)
                            .prefetchingCovers(after: entry.index, in: shelf.items, ahead: 6, pixels: ArtworkSize.card) { [$0.thumbnailUrl] }
                    }
                }
                .padding(.horizontal, BrowseMetrics.gutter)
            }
            .scrollClipDisabled()
        }
        .padding(.bottom, BrowseMetrics.shelfBottom)
    }
}

extension View {
    /// When this shelf appears, starts loading the first cards of the two shelves below it, so a
    /// shelf scrolled up into view has its covers (a sideways row's cards warm each other).
    func prefetchingShelfCovers(after index: Int, in shelves: [HomeShelf]) -> some View {
        prefetchingCovers(after: index, in: shelves, ahead: 2, pixels: ArtworkSize.card) {
            $0.items.prefix(6).map(\.thumbnailUrl)
        }
    }
}

/// Equal-height cards with room for a video's full thumbnail.
struct HomeShelfCard: View {
    @Environment(AppSettings.self) private var settings
    let item: ShelfItem
    let isCurrent: Bool

    var body: some View {
        let height = BrowseMetrics.shelfCardWidth
        let width = height * settings.thumbnailAspect(isVideo: item.isVideo)
        VStack(alignment: .leading, spacing: 0) {
            CroppedArtwork(raw: item.thumbnailUrl, pixels: ArtworkSize.card, width: width, height: height, cornerRadius: 12)
                .playingOverlay(isCurrent)
            Text(item.title)
                .font(BrowseFont.title)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .padding(.top, 10)
            Text(ShelfLocalization.cardSubtitle(item.subtitle))
                .font(BrowseFont.body)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(width: width, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isCurrent ? L10n.nowPlaying : "")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("shelfCard")
    }
}

/// `HeroShelf`: the lead shelf's big cards, 70% of the page wide so the next one peeks in.
struct HeroShelf: View {
    let shelf: HomeShelf
    let width: CGFloat
    let onOpen: (ShelfItem) -> Void
    var onMenu: ((ShelfItem) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BrowseSectionHeader(title: shelf.title, subtitle: shelf.subtitle)
            HeroCardsRow(items: shelf.items, width: width, onOpen: onOpen, onMenu: onMenu)
        }
        .padding(.bottom, BrowseMetrics.shelfBottom)
    }
}

private struct HeroCardsRow: View {
    @Environment(PlayerController.self) private var player
    let items: [ShelfItem]
    let width: CGFloat
    let onOpen: (ShelfItem) -> Void
    var onMenu: ((ShelfItem) -> Void)?

    var body: some View {
        let cardWidth = BrowseMetrics.heroCardWidth(width)
        let playing = PlayingMatch.shelf(items, current: player.currentSong)
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: BrowseMetrics.cardSpacing) {
                ForEach(IndexedShelfItem.list(items)) { entry in
                    HeroCard(item: entry.item, width: cardWidth, isCurrent: playing.contains(entry.index))
                        .cardGestures(item: entry.item, onOpen: onOpen, onMenu: onMenu)
                        .prefetchingCovers(after: entry.index, in: items, ahead: 2, pixels: ArtworkSize.header) { [$0.thumbnailUrl] }
                }
            }
            .padding(.horizontal, BrowseMetrics.gutter)
        }
        .scrollClipDisabled()
    }
}

/// `HeroCard`: artwork with the caption laid over a dark scrim, as on Apple Music's Listen Now.
struct HeroCard: View {
    @Environment(AppSettings.self) private var settings
    let item: ShelfItem
    let width: CGFloat
    let isCurrent: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let aspect = item.isVideo ? settings.thumbnailAspect(isVideo: true) : BrowseMetrics.heroCardRatio
        Color.clear
            .frame(width: width, height: width / aspect)
            .overlay { ArtworkImage(item.thumbnailUrl, pixels: ArtworkSize.header, cornerRadius: 0) }
            .overlay(alignment: .bottomLeading) { caption }
            .playingOverlay(isCurrent)
            .clipShape(shape)
            .overlay(shape.strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5))
            .contentShape(shape)
            .accessibilityElement(children: .combine)
            .accessibilityValue(isCurrent ? L10n.nowPlaying : "")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("heroCard")
    }

    private var caption: some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(BrowseFont.titleLarge)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if !item.subtitle.trimmingCharacters(in: .whitespaces).isEmpty {
                    Text(ShelfLocalization.cardSubtitle(item.subtitle))
                        .font(BrowseFont.body)
                        .foregroundStyle(.white.opacity(0.72))
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 34)
            .padding(.bottom, 14)
            .background(LinearGradient(colors: [.clear, .black.opacity(0.78)], startPoint: .top, endPoint: .bottom))
    }
}

/// `RecentShelf`: the listener's history, as four-track columns scrolling sideways (the artist
/// page's Top songs treatment) or as big cards; the heading's button flips between the two and
/// the choice is remembered.
struct RecentShelf: View {
    @Environment(PlayerController.self) private var player
    let shelf: HomeShelf
    let width: CGFloat
    let onOpen: (ShelfItem) -> Void
    var onMenu: ((ShelfItem) -> Void)?

    @Environment(AppSettings.self) private var settings
    private static let tracksPerColumn = 4

    var body: some View {
        let isList = settings.homeRecentsViewType == .list
        VStack(alignment: .leading, spacing: 0) {
            BrowseSectionHeader(title: shelf.title, subtitle: shelf.subtitle, trailing: AnyView(toggle(isList: isList)))
            if isList {
                let playing = PlayingMatch.shelf(shelf.items, current: player.currentSong)
                let columnWidth = BrowseMetrics.trackColumnWidth(width)
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(alignment: .top, spacing: 12) {
                        ForEach(columns) { column in
                            VStack(spacing: 0) {
                                ForEach(column.entries) { entry in
                                    RecentTrackRow(item: entry.item, isCurrent: playing.contains(entry.index), onOpen: onOpen, onMenu: onMenu)
                                }
                            }
                            .frame(width: columnWidth, alignment: .top)
                        }
                    }
                    .padding(.horizontal, BrowseMetrics.gutter)
                }
                // A free-scrolling row, as HomeScreen.kt's plain LazyRow (no snapping).
                .scrollClipDisabled()
            } else {
                HeroCardsRow(items: shelf.items, width: width, onOpen: onOpen, onMenu: onMenu)
            }
        }
        .padding(.bottom, BrowseMetrics.shelfBottom)
    }

    private var columns: [RecentColumn] {
        let entries = IndexedShelfItem.list(shelf.items)
        return stride(from: 0, to: entries.count, by: Self.tracksPerColumn).map { start in
            let slice = Array(entries[start..<min(start + Self.tracksPerColumn, entries.count)])
            return RecentColumn(id: slice.map(\.id).joined(separator: "|"), entries: slice)
        }
    }

    private func toggle(isList: Bool) -> some View {
        Button {
            Haptics.shared.play(.select)
            settings.homeRecentsViewType = isList ? .grid : .list
        } label: {
            Image(systemName: isList ? AppSymbol.gridView : AppSymbol.listView)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 32, height: 32)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isList ? L10n.switchToGridView : L10n.switchToListView)
        .accessibilityIdentifier("home.recentsLayout")
    }
}

private struct RecentColumn: Identifiable {
    let id: String
    let entries: [IndexedShelfItem]
}

/// Stable content-derived identity for horizontal shelf cards, distinguishing duplicates without index flash.
struct IndexedShelfItem: Identifiable {
    let id: String
    let index: Int
    let item: ShelfItem

    static func list(_ items: [ShelfItem]) -> [IndexedShelfItem] {
        var counts: [String: Int] = [:]
        return items.enumerated().map { index, item in
            let base = item.videoId.map { "v:\($0)" }
                ?? item.browseId.map { "b:\($0)" }
                ?? "t:\(item.title)|\(item.subtitle)"
            let occurrence = counts[base, default: 0]
            counts[base] = occurrence + 1
            let id = occurrence == 0 ? base : "\(base)#\(occurrence)"
            return IndexedShelfItem(id: id, index: index, item: item)
        }
    }
}

/// `RecentTrackRow`: a compact track row with a More button (the long-press menu).
private struct RecentTrackRow: View {
    let item: ShelfItem
    let isCurrent: Bool
    let onOpen: (ShelfItem) -> Void
    var onMenu: ((ShelfItem) -> Void)?

    /// Set when the hold opened the sheet: the fill clears and the release isn't a tap. A new touch
    /// clears it, and so does the button when it skips (Search's `holdWithoutTap`).
    @State private var held = false

    var body: some View {
        // A button, so the row lights under the finger and clears on a scroll, as Search's rows
        // do. The More button sits over the row rather than in its label, a button of its own.
        Button {
            if held { held = false } else { onOpen(item) }
        } label: {
            row.contentShape(Rectangle())
        }
        .buttonStyle(SwipeableRowButtonStyle(swiping: held))
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.4)
                .onChanged { _ in held = false }
                .onEnded { _ in
                    held = true
                    onMenu?(item)
                }
        )
        .overlay(alignment: .trailing) { if onMenu != nil { moreButton } }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onOpen(item) }
        .accessibilityActions {
            if let onMenu, item.hasCardMenu {
                Button(L10n.more) { onMenu(item) }
            }
        }
        .accessibilityValue(isCurrent ? L10n.nowPlaying : "")
        .accessibilityIdentifier("recentTrack")
    }

    private var row: some View {
        HStack(spacing: 12) {
            ArtworkImage(item.thumbnailUrl, pixels: ArtworkSize.row, cornerRadius: 7)
                .trackThumbnailFrame(isVideo: item.isVideo, height: 48)
                .playingOverlay(isCurrent)
            VStack(alignment: .leading, spacing: 0) {
                Text(item.title)
                    .font(BrowseFont.title)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(item.subtitle)
                    .font(BrowseFont.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if onMenu != nil {
                moreButton.hidden().accessibilityHidden(true)
            }
        }
        .padding(.vertical, 4)
    }

    private var moreButton: some View {
        MenuAnchorButton(showsPreviewCard: false) {
            onMenu?(item)
        } label: {
            Image(systemName: AppSymbol.more)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 36, height: 36)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.more)
    }
}

extension View {
    /// Tap opens a card; holding it (Android's `combinedClickable` long click) opens its menu.
    func cardGestures(item: ShelfItem, onOpen: @escaping (ShelfItem) -> Void, onMenu: ((ShelfItem) -> Void)?) -> some View {
        modifier(CardGestures(item: item, onOpen: onOpen, onMenu: onMenu))
    }
}

/// A card's tap and hold. A tap shows nothing; a hold that opens a menu grows the card
/// (`CardHold`) until the sheet opens, then it settles back.
private struct CardGestures: ViewModifier {
    let item: ShelfItem
    let onOpen: (ShelfItem) -> Void
    let onMenu: ((ShelfItem) -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pressedAt: Date?
    /// When the press ended; the card holds the size it had then until it settles.
    @State private var releasedAt: Date?
    @State private var menuFrame = MenuFrameBox()
    @Environment(AppRouter.self) private var router

    func body(content: Content) -> some View {
        // The timeline only runs while the card grows; a resting card draws once.
        TimelineView(.animation(paused: pressedAt == nil || releasedAt != nil || reduceMotion)) { context in
            content.scaleEffect(scale(at: context.date))
        }
        .contentShape(Rectangle())
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { menuFrame.rect = $0 }
        .onTapGesture { onOpen(item) }
        // The hold the card already had: pressing adds no gesture, so a scroll starts as before
        // and ends the press.
        .onLongPressGesture(minimumDuration: 0.4) {
            guard onMenu != nil, item.hasCardMenu else { return }
            release()
            router.armMenuSourceFrame(menuFrame.rect)
            onMenu?(item)
        } onPressingChanged: { pressing in
            guard onMenu != nil, item.hasCardMenu else { return }
            if pressing {
                pressedAt = .now
                releasedAt = nil
            } else {
                release()
            }
        }
        .accessibilityAction { onOpen(item) }
        .accessibilityActions {
            // Only where holding the card opens something: not on a mood page's cards, and
            // not on an artist (MainActivity's onBrowseLongPress skips artists).
            if let onMenu, item.hasCardMenu {
                Button(L10n.more) { onMenu(item) }
            }
        }
    }

    private func scale(at date: Date) -> CGFloat {
        guard let pressedAt else { return 1 }
        return CardHold.scale(after: (releasedAt ?? date).timeIntervalSince(pressedAt), reduceMotion: reduceMotion)
    }

    private func release() {
        guard pressedAt != nil, releasedAt == nil else { return }
        releasedAt = .now
        // Settle on the next turn of the main loop: presenting the sheet holds it for a moment
        // (about 0.3 s on the iPad simulator), and a settle started now would be over, a jump,
        // by the time the card drew again.
        Task {
            withAnimation(.easeOut(duration: CardHold.settle)) { pressedAt = nil }
        }
    }
}

/// How much a held card has grown. iOS lifts a card only for its own menu and Home keeps its sheet,
/// so this follows the Library tile's lift as measured on the iPad (150 to 162 pt): nothing for the
/// first 0.1 s, so a tap or the start of a scroll shows nothing, then +3% at 0.2 s, +6% at 0.33 s,
/// +8% at 0.54 s. The sheet opens at 0.4 s and the card settles back over `settle`. Reduce Motion
/// keeps the card still.
enum CardHold {
    static let delay: TimeInterval = 0.1
    static let rise: TimeInterval = 0.44
    static let settle: TimeInterval = 0.2
    static let growth: CGFloat = 0.08

    static func scale(after elapsed: TimeInterval, reduceMotion: Bool) -> CGFloat {
        guard !reduceMotion else { return 1 }
        let x = CGFloat(min(max((elapsed - delay) / rise, 0), 1))
        return 1 + growth * (1 - (1 - x) * (1 - x))
    }
}

extension ShelfItem {
    /// Whether holding the card opens a menu: a track's, or an album's / playlist's (never an
    /// artist's), as BrowseNavigator.openCardMenu decides.
    var hasCardMenu: Bool {
        if shelfSong != nil { return true }
        guard let page = shelfBrowseItem else { return false }
        return page.type != .artist
    }
}
