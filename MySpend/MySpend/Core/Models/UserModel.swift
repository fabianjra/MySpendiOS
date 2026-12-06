//
//  UserModel.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 5/12/26.
//

import Foundation

struct UserModel: Codable, Identifiable, Equatable, Hashable {
    
    var id = UUID()
    let name: String
    let email: String
    let phone: String
    let dateCreated: Date
    
    init(name: String = "", email: String = "", phone: String = "") {
        self.name = name
        self.email = email
        self.phone = phone
        self.dateCreated = .init()
    }
    
    init(_ entity: User) {
        self.id = entity.id ?? UUID()
        self.name = entity.name ?? ""
        self.email = entity.email ?? ""
        self.phone = entity.phone ?? ""
        self.dateCreated = entity.dateCreated ?? .init()
    }
}
