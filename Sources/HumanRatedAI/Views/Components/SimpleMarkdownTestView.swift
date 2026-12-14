// SimpleMarkdownTestView.swift
// Test view for the SimpleMarkdown renderer

import SwiftUI

struct SimpleMarkdownTestView: View {
    let testMarkdown = """
    # Main Title
    
    This is a **bold** paragraph with *italic* text and `inline code`.
    
    You can also have [links](https://skip.tools) that should be tappable.
    
    ## Code Example
    
    ```swift
    func hello() {
        print("Hello, World!")
        let x = 42
    }
    ```
    
    ## Table Example
    
    | Language | Difficulty | Popularity |
    |----------|------------|------------|
    | Swift    | Medium     | High       |
    | Python   | Easy       | Very High  |
    | Rust     | Hard       | Growing    |
    
    ## List Examples
    
    ### Unordered List:
    - First item
    - Second item with **bold text**
    - Third item with `code`
    
    ### Ordered List:
    1. First ordered item
    2. Second ordered item
    3. Third ordered item
    
    ## Mixed Content
    
    Here's a paragraph with **bold**, *italic*, and `code` all together.
    
    ```python
    def is_palindrome(s):
        cleaned = ''.join(c.lower() for c in s if c.isalnum())
        return cleaned == cleaned[::-1]
    
    print(is_palindrome("A man, a plan, a canal: Panama"))
    ```
    
    ### Another Header
    
    Regular text continues here with more content.
    """
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Test the SimpleMarkdown component
                    VStack(alignment: .leading) {
                        Text("SimpleMarkdown Renderer Test")
                            .font(.title2)
                            .fontWeight(.bold)
                            .padding(.bottom)
                        
                        SimpleMarkdown(content: testMarkdown)
                            .padding(12)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(16)
                    }
                }
                .padding()
            }
            .navigationTitle("Markdown Test")
        }
    }
}

// MARK: - Preview
struct SimpleMarkdownTestView_Previews: PreviewProvider {
    static var previews: some View {
        SimpleMarkdownTestView()
    }
}
