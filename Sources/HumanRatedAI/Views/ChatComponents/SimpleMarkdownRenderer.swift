// SimpleMarkdownRenderer.swift
// A Skip.tools-compatible single-file markdown renderer for SwiftUI
// Supports: headers, bold, italic, code blocks, tables, lists, links

import SwiftUI

struct SimpleMarkdown: View {
    let content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(parseMarkdown(content), id: \.id) { element in
                renderElement(element)
            }
        }
    }
    
    private func renderElement(_ element: MarkdownElement) -> some View {
        Group {
            switch element.type {
            case .header(let level):
                Text(element.content)
                    .font(headerFont(level: level))
                    .fontWeight(Font.Weight.bold)
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
            case .paragraph:
                renderAttributedText(element.content)
                    .padding(.vertical, 2)
                
            case .codeBlock:
                Text(element.content)
                    .font(Font.system(Font.TextStyle.body, design: Font.Design.monospaced))
                    .padding(12)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
                
            case .table:
                SimpleTable(content: element.content)
                    .padding(.vertical, 4)
                
            case .list:
                SimpleList(content: element.content, isOrdered: element.isOrdered)
                    .padding(.vertical, 2)
            }
        }
    }
    
    private func headerFont(level: Int) -> Font {
        switch level {
        case 1: return Font.largeTitle
        case 2: return Font.title
        case 3: return Font.title2
        case 4: return Font.title3
        case 5: return Font.headline
        default: return Font.subheadline
        }
    }
    
    // Render text with inline markdown (bold, italic, code, links)
    private func renderAttributedText(_ text: String) -> some View {
        // For Skip compatibility, use a simpler approach with HStack
        let segments = parseInlineMarkdown(text)
        
        return HStack(spacing: 0) {
            ForEach(Array(segments.enumerated()), id: \.offset) { _, segment in
                if let url = segment.linkURL {
                    Link(segment.text, destination: url)
                        .font(Font.body)
                        .foregroundColor(Color.blue)
                } else {
                    Text(segment.text)
                        .font(segment.isCode ? Font.system(Font.TextStyle.body, design: Font.Design.monospaced) : Font.body)
                        .fontWeight(segment.isBold ? Font.Weight.bold : Font.Weight.regular)
                        .italic(segment.isItalic)
                        .padding(segment.isCode ? EdgeInsets(top: 2, leading: 4, bottom: 2, trailing: 4) : EdgeInsets())
                        .background(segment.isCode ? Color.gray.opacity(0.2) : Color.clear)
                        .cornerRadius(segment.isCode ? 4.0 : 0.0)
                }
            }
        }
    }
    
    // Parse inline markdown into segments
    private func parseInlineMarkdown(_ text: String) -> [InlineSegment] {
        var segments: [InlineSegment] = []
        var remaining = text
        
        while !remaining.isEmpty {
            // Find the next markdown pattern
            let patterns: [(String, (String) -> InlineSegment?)] = [
                ("**", { content in InlineSegment(text: content, isBold: true) }),
                ("*", { content in InlineSegment(text: content, isItalic: true) }),
                ("`", { content in InlineSegment(text: content, isCode: true) }),
                ("[", parseLink)
            ]
            
            var foundPattern = false
            
            for (pattern, handler) in patterns {
                if let range = remaining.range(of: pattern) {
                    // Add text before the pattern
                    let beforeText = String(remaining[..<range.lowerBound])
                    if !beforeText.isEmpty {
                        segments.append(InlineSegment(text: beforeText))
                    }
                    
                    // Process the pattern
                    let afterPattern = String(remaining[range.upperBound...])
                    if let endRange = afterPattern.range(of: pattern) {
                        let content = String(afterPattern[..<endRange.lowerBound])
                        if let segment = handler(content) {
                            segments.append(segment)
                        }
                        remaining = String(afterPattern[endRange.upperBound...])
                        foundPattern = true
                        break
                    }
                }
            }
            
            if !foundPattern {
                // No more patterns found, add remaining text
                segments.append(InlineSegment(text: remaining))
                break
            }
        }
        
        return segments
    }
    
    private func parseLink(_ content: String) -> InlineSegment? {
        // Parse [text](url) pattern
        if let closeRange = content.range(of: "](") {
            let linkText = String(content[..<closeRange.lowerBound])
            let urlPart = String(content[closeRange.upperBound...])
            if let endRange = urlPart.range(of: ")") {
                let urlString = String(urlPart[..<endRange.lowerBound])
                if let url = URL(string: urlString) {
                    return InlineSegment(text: linkText, linkURL: url)
                }
            }
        }
        return nil
    }
}

// Structure for inline text segments
struct InlineSegment {
    let text: String
    let isBold: Bool
    let isItalic: Bool
    let isCode: Bool
    let linkURL: URL?
    
    init(text: String, isBold: Bool = false, isItalic: Bool = false, isCode: Bool = false, linkURL: URL? = nil) {
        self.text = text
        self.isBold = isBold
        self.isItalic = isItalic
        self.isCode = isCode
        self.linkURL = linkURL
    }
}

// Simple table renderer
struct SimpleTable: View {
    let content: String
    
    var body: some View {
        let rows = parseTableRows(content)
        
        VStack(alignment: .leading, spacing: 1) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(spacing: 1) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, cell in
                        Text(cell.trimmingCharacters(in: .whitespaces))
                            .font(index == 0 ? Font.headline : Font.body)
                            .fontWeight(index == 0 ? Font.Weight.bold : Font.Weight.regular)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(index == 0 ? Color.gray.opacity(0.2) : Color.gray.opacity(0.05))
                    }
                }
            }
        }
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
    
    private func parseTableRows(_ content: String) -> [[String]] {
        let lines = content.components(separatedBy: .newlines)
        return lines.compactMap { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.contains("|") && !trimmed.contains("---") {
                return trimmed.components(separatedBy: "|")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
            }
            return nil
        }.filter { !$0.isEmpty }
    }
}

// Simple list renderer
struct SimpleList: View {
    let content: String
    let isOrdered: Bool
    
    var body: some View {
        let items = parseListItems(content)
        
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .top, spacing: 8) {
                    Text(isOrdered ? "\(index + 1)." : "•")
                        .font(Font.body)
                        .foregroundColor(Color.secondary)
                        .frame(width: 20, alignment: .leading)
                    Text(item.trimmingCharacters(in: .whitespaces))
                        .font(Font.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
    
    private func parseListItems(_ content: String) -> [String] {
        let lines = content.components(separatedBy: .newlines)
        return lines.compactMap { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
                return String(trimmed.dropFirst(2))
            } else if trimmed.contains(".") {
                // Simple ordered list detection
                let components = trimmed.components(separatedBy: ". ")
                if components.count > 1 {
                    return components.dropFirst().joined(separator: ". ")
                }
            }
            return nil
        }.filter { !$0.isEmpty }
    }
}

// Markdown parsing logic
struct MarkdownElement {
    let id = UUID()
    let type: MarkdownElementType
    let content: String
    let isOrdered: Bool
    
    init(type: MarkdownElementType, content: String, isOrdered: Bool = false) {
        self.type = type
        self.content = content
        self.isOrdered = isOrdered
    }
}

enum MarkdownElementType: Equatable {
    case header(level: Int)
    case paragraph
    case codeBlock
    case table
    case list
}

// Helper function for Skip compatibility - replaces Character.isNumber
private func isDigit(_ character: Character) -> Bool {
    return character >= "0" && character <= "9"
}

private func parseMarkdown(_ content: String) -> [MarkdownElement] {
    let lines = content.components(separatedBy: .newlines)
    var elements: [MarkdownElement] = []
    var currentElement: [String] = []
    var currentType: MarkdownElementType?
    var inCodeBlock = false
    
    for line in lines {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        
        // Code block detection
        if trimmed.hasPrefix("```") {
            if inCodeBlock {
                // End code block
                if !currentElement.isEmpty {
                    elements.append(MarkdownElement(type: .codeBlock, content: currentElement.joined(separator: "\n")))
                }
                currentElement = []
                currentType = nil
                inCodeBlock = false
            } else {
                // Start code block
                finishCurrentElement(&elements, &currentElement, &currentType)
                inCodeBlock = true
                currentType = .codeBlock
            }
            continue
        }
        
        if inCodeBlock {
            currentElement.append(line)
            continue
        }
        
        // Header detection
        if let headerLevel = detectHeader(trimmed) {
            finishCurrentElement(&elements, &currentElement, &currentType)
            let headerText = String(trimmed.dropFirst(headerLevel + 1)) // Remove # and space
            elements.append(MarkdownElement(type: .header(level: headerLevel), content: headerText))
            continue
        }
        
        // Table detection
        if trimmed.contains("|") && !trimmed.isEmpty {
            if currentType != .table {
                finishCurrentElement(&elements, &currentElement, &currentType)
                currentType = .table
            }
            currentElement.append(line)
            continue
        }
        
        // List detection
        if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") || (trimmed.contains(". ") && trimmed.first.map(isDigit) == true) {
            if currentType != .list {
                finishCurrentElement(&elements, &currentElement, &currentType)
                let isOrdered = trimmed.first.map(isDigit) == true
                currentType = .list
            }
            currentElement.append(line)
            continue
        }
        
        // Regular paragraph
        if !trimmed.isEmpty {
            if currentType != .paragraph {
                finishCurrentElement(&elements, &currentElement, &currentType)
                currentType = .paragraph
            }
            currentElement.append(line)
        } else {
            finishCurrentElement(&elements, &currentElement, &currentType)
        }
    }
    
    finishCurrentElement(&elements, &currentElement, &currentType)
    return elements
}

private func detectHeader(_ line: String) -> Int? {
    if line.hasPrefix("###### ") { return 6 }
    if line.hasPrefix("##### ") { return 5 }
    if line.hasPrefix("#### ") { return 4 }
    if line.hasPrefix("### ") { return 3 }
    if line.hasPrefix("## ") { return 2 }
    if line.hasPrefix("# ") { return 1 }
    return nil
}

private func finishCurrentElement(_ elements: inout [MarkdownElement], 
                                 _ currentElement: inout [String], 
                                 _ currentType: inout MarkdownElementType?) {
    guard let type = currentType, !currentElement.isEmpty else {
        currentElement = []
        currentType = nil
        return
    }
    
    let content = currentElement.joined(separator: "\n")
    let isOrdered = currentElement.first?.first.map(isDigit) == true
    
    elements.append(MarkdownElement(type: type, content: content, isOrdered: isOrdered))
    currentElement = []
    currentType = nil
}
