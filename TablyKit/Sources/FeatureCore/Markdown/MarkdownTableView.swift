import SwiftUI
import TablyDesignSystem
import TablyMarkdown

struct MarkdownTableView: View {
    @Environment(\.markdownFootnotes) private var footnotes
    let table: MarkdownTable

    var body: some View {
        MarkdownHorizontalScroll {
            Grid(alignment: .leading, horizontalSpacing: .spaceL, verticalSpacing: .spaceS) {
                GridRow {
                    ForEach(Array(table.header.enumerated()), id: \.offset) { column, cell in
                        Text(
                            MarkdownText.attributed(
                                cell, style: .subheadline, bold: true, footnotes: footnotes)
                        )
                        .font(.subheadline.weight(.semibold))
                        .cellWidth(alignment(column))
                        .gridColumnAlignment(alignment(column))
                    }
                }
                Divider()
                ForEach(Array(table.rows.enumerated()), id: \.offset) { _, row in
                    GridRow {
                        ForEach(Array(row.enumerated()), id: \.offset) { column, cell in
                            Text(
                                MarkdownText.attributed(
                                    cell, style: .subheadline, footnotes: footnotes)
                            )
                            .font(.subheadline)
                            .cellWidth(alignment(column))
                        }
                    }
                }
            }
            .padding(.spaceM)
        }
        .contentSurface(in: .rect(cornerRadius: .radiusM))
        .accessibilityElement(children: .contain)
        .accessibilityChildren {
            Text(verbatim: MarkdownText.headerLabel(table.header)).accessibilityAddTraits(.isHeader)
            ForEach(Array(table.rows.enumerated()), id: \.offset) { _, row in
                Text(verbatim: MarkdownText.rowLabel(header: table.header, row: row))
            }
        }
    }

    private func alignment(_ column: Int) -> HorizontalAlignment {
        table.horizontalAlignment(ofColumn: column)
    }
}

extension View {
    fileprivate func cellWidth(_ alignment: HorizontalAlignment) -> some View {
        fontDesign(nil)
            .frame(
                maxWidth: .readableColumn / 3,
                alignment: Alignment(horizontal: alignment, vertical: .center)
            )
            .fixedSize(horizontal: false, vertical: true)
    }
}
