//
//  PosterDevice.swift
//  Postr
//
//  Created by Brady Hibbard on 9/21/25.
//

import Foundation

struct PosterDevice: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var ipAddress: String
    var isPrimary: Bool
    var lastSyncAt: Date?

    init(id: UUID = UUID(),
         name: String,
         ipAddress: String,
         isPrimary: Bool = false,
         lastSyncAt: Date? = nil) {
        self.id = id
        self.name = name
        self.ipAddress = ipAddress
        self.isPrimary = isPrimary
        self.lastSyncAt = lastSyncAt
    }
}

