// This is free software: you can redistribute and/or modify it
// under the terms of the GNU General Public License 3.0
// as published by the Free Software Foundation https://fsf.org

//
//  Message.swift
//  human-rated-ai
//
//  Created by Claude 3.7 Sonet, Denis Bystruev on 4/8/25.
//

import Foundation

enum MessageType {
    case welcome      // Human-designed welcome message (preserve formatting)
    case aiResponse   // AI-generated response (apply paragraph spacing)
    case userMessage  // User message (preserve formatting)
}

struct Message: Identifiable {
    let id = UUID()
    let content: String
    let isUser: Bool
    let timestamp: Date
    let imageURL: URL? // Add support for images
    let messageType: MessageType // Track message type for formatting
    
    // Convenience initializer for text-only messages (defaults to appropriate type)
    init(content: String, isUser: Bool, timestamp: Date) {
        self.content = content
        self.isUser = isUser
        self.timestamp = timestamp
        self.imageURL = nil
        self.messageType = isUser ? .userMessage : .aiResponse
    }
    
    // Full initializer with image support (defaults to appropriate type)
    init(content: String, isUser: Bool, timestamp: Date, imageURL: URL?) {
        self.content = content
        self.isUser = isUser
        self.timestamp = timestamp
        self.imageURL = imageURL
        self.messageType = isUser ? .userMessage : .aiResponse
    }
    
    // Full initializer with message type control
    init(content: String, isUser: Bool, timestamp: Date, imageURL: URL? = nil, messageType: MessageType) {
        self.content = content
        self.isUser = isUser
        self.timestamp = timestamp
        self.imageURL = imageURL
        self.messageType = messageType
    }
}

extension Message: Equatable {
    static func == (lhs: Message, rhs: Message) -> Bool {
        lhs.id == rhs.id
    }
}
