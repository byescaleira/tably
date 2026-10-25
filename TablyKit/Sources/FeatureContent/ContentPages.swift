#if os(tvOS)
    import FeatureCore
    import SwiftUI
    import TablyDesignSystem

    struct ContentPages: View {
        @Environment(ContentModel.self) private var content
        @State private var showsComments = false

        var body: some View {
            ModelHost(PageReader(content: content)) {
                if showsComments {
                    PageComments()
                        .onExitCommand { showsComments = false }
                } else {
                    PageReaderView { showsComments = true }
                }
            }
        }
    }

    private struct PageComments: View {
        var body: some View {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: .spaceXL) {
                    ContentComments()
                }
                .padding(.horizontal, .spaceInset)
                .padding(.vertical, .spaceL)
            }
            .readableWidth()
        }
    }

    private struct PageReaderView: View {
        @Environment(PageReader.self) private var reader
        @Environment(ContentModel.self) private var content
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @FocusState private var isFocused: Bool
        let readComments: () -> Void

        var body: some View {
            VStack(spacing: .spaceL) {
                Button(action: advance) {
                    SpreadView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .onGeometryChange(for: CGSize.self) {
                            $0.size
                        } action: {
                            reader.size = $0
                        }
                        .overlay(alignment: .topLeading) { PageMeasurer() }
                        .clipped()
                }
                .buttonStyle(PageButtonStyle())
                .focused($isFocused)
                .defaultFocus($isFocused, true)
                .onMoveCommand(perform: move)
                .accessibilityLabel(Text(content.displayedTitle))
                .accessibilityValue(Text(reader.indicator))
                if !reader.pages.isEmpty {
                    PageFooter(indicator: reader.indicator, hint: reader.hint)
                }
            }
            .padding(.horizontal, .spaceInset)
            .padding(.vertical, .spaceL)
            .onChange(of: reader.spreads) { reader.pagesChanged() }
            .onChange(of: reader.spread) {
                Task { await content.readingProgressChanged(reader.progress) }
            }
            .onDisappear {
                Task { await content.readingProgressChanged(reader.progress, force: true) }
            }
        }

        private func advance() {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                if reader.advance() == .comments { readComments() }
            }
        }

        private func move(_ direction: MoveCommandDirection) {
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                switch direction {
                case .right: _ = reader.advance()
                case .left: _ = reader.goBack()
                default: break
                }
            }
        }
    }

    private struct SpreadView: View {
        @Environment(PageReader.self) private var reader
        @Environment(ContentModel.self) private var content

        var body: some View {
            let pages = reader.pages
            HStack(alignment: .top, spacing: PageReader.gap) {
                ForEach(reader.visiblePages, id: \.self) { index in
                    if pages.indices.contains(index) {
                        PageView(page: pages[index], items: content.readerItems)
                            .frame(
                                width: reader.columnWidth, height: reader.pageHeight,
                                alignment: .topLeading
                            )
                            .clipped()
                    } else {
                        Color.clear.frame(width: reader.columnWidth, height: reader.pageHeight)
                    }
                }
            }
            .id(reader.spread)
            .transition(.opacity)
        }
    }

    private struct PageMeasurer: View {
        @Environment(PageReader.self) private var reader
        @Environment(ContentModel.self) private var content

        var body: some View {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: "Tably")
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        reader.oneLine = $0
                    }
                Text(verbatim: "Tably\nTably")
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        reader.twoLines = $0
                    }
                Text(verbatim: "Tably\nTably")
                    .font(MarkdownStyle.codeFont)
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        reader.codeTwoLines = $0
                    }
                Text(verbatim: "Tably")
                    .font(MarkdownStyle.codeFont)
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        reader.codeOneLine = $0
                    }
                ForEach(content.readerItems, id: \.self) { item in
                    VStack(alignment: .leading, spacing: 0) {
                        Color.clear.frame(height: 0)
                        ReaderItemView(item: item)
                    }
                    .frame(width: reader.columnWidth, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        reader.heights[item] = $0
                    }
                }
            }
            .hidden()
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }

    private struct PageView: View {
        let page: ReaderPage
        let items: [ReaderItem]

        var body: some View {
            VStack(alignment: .leading, spacing: PageReader.spacing) {
                ForEach(page.items, id: \.self) { index in
                    if items.indices.contains(index) {
                        ReaderItemView(item: items[index])
                    }
                }
                if let slice = page.slice, items.indices.contains(slice.item) {
                    ReaderItemView(item: items[slice.item])
                        .fixedSize(horizontal: false, vertical: true)
                        .offset(y: -CGFloat(slice.offset))
                        .frame(height: CGFloat(slice.height), alignment: .topLeading)
                        .clipped()
                }
            }
        }
    }

    private struct ReaderItemView: View {
        @Environment(ContentModel.self) private var content
        let item: ReaderItem

        var body: some View {
            switch item {
            case .header:
                PageHeader()
            case .block(let index):
                if let document = content.displayedDocument {
                    MarkdownPart(document, block: index)
                }
            case .footnotes:
                if let document = content.displayedDocument {
                    MarkdownPart(document, block: nil)
                }
            }
        }
    }

    private struct PageHeader: View {
        @Environment(ContentModel.self) private var content

        var body: some View {
            VStack(alignment: .leading, spacing: .spaceS) {
                Text(content.displayedTitle).font(.titleLarge)
                Text(
                    verbatim: [content.bylineAuthor, content.dateText].compactMap(\.self)
                        .joined(separator: " · ")
                )
                .font(.rowDetail)
                .foregroundStyle(.secondary)
                if let stats = content.statsText {
                    Text(stats).font(.rowDetail.weight(.semibold))
                }
                if let source = content.sourceText {
                    Text(source).font(.rowDetail).foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, .spaceS)
        }
    }

    private struct PageFooter: View {
        let indicator: String
        let hint: String

        var body: some View {
            HStack(spacing: .spaceL) {
                Text(indicator).font(.rowTitle).monospacedDigit()
                Spacer()
                Text(hint).font(.rowTitle.weight(.regular)).foregroundStyle(.secondary)
            }
            .accessibilityHidden(true)
        }
    }

    private struct PageButtonStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            FocusMark(label: configuration.label)
        }
    }

    private struct FocusMark<Label: View>: View {
        @Environment(\.isFocused) private var isFocused
        @Environment(\.appTint) private var appTint
        let label: Label

        var body: some View {
            label.overlay(alignment: .bottom) {
                Capsule()
                    .fill(appTint)
                    .frame(width: .ring, height: .spaceXS)
                    .opacity(isFocused ? 1 : 0)
            }
        }
    }
#endif
