// This is free software: you can redistribute and/or modify it
// under the terms of the GNU General Public License 3.0
// as published by the Free Software Foundation https://fsf.org

//
//  String+LocalizedStringKey.swift
//  human-rated-ai
//
//  Created by Claude for Denis Bystruev
//

import SwiftUI

extension String {
    /// Converts String to LocalizedStringKey for markdown rendering
    var markdown: LocalizedStringKey {
        LocalizedStringKey(self)
    }
}
