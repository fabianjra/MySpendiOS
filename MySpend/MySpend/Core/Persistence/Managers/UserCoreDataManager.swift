//
//  UserCoreDataManager.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 5/12/26.
//

import CoreData

struct UserCoreDataManager {
    
    private let viewContext: NSManagedObjectContext
    
    init(_ viewContext: NSManagedObjectContext) {
        self.viewContext = viewContext
    }
    
    private typealias predicate = CDConstants.Predicate
    
    
    func fetchAll(predicateFormat: String = "",
                  predicateArgs: [Any] = []) async throws -> [UserModel] {
        
        try await viewContext.perform {
            let entities = try CoreDataUtilities.fetchAll(User.self,
                                                          predicateFormat: predicateFormat,
                                                          predicateArgs: predicateArgs,
                                                          viewContext: viewContext)
            return entities.map { UserModel($0) }
        }
    }
    
    func create(_ model: UserModel) async throws {
        try await viewContext.perform {
            
            let entity = User(context: viewContext)
            
            entity.id = model.id
            entity.name = model.name
            entity.email = model.email
            entity.phone = model.phone
            entity.dateCreated = model.dateCreated
            
            try viewContext.save()
        }
    }
    
    func update(_ model: UserModel) async throws {
        try await viewContext.perform {
            
            guard let entity = try CoreDataUtilities.fetch(byID: model.id.uuidString,
                                                           entity: User.self,
                                                           viewContextArg: viewContext) else {
                throw CDError.notFoundUpdate(entity: User.entityName)
            }
            
            entity.name = model.name
            entity.email = model.email
            entity.phone = model.phone
            
            try viewContext.save()
        }
    }
    
    func delete(_ model: UserModel) async throws {
        try await viewContext.perform {
            try CoreDataUtilities.delete(byID: model.id.uuidString, entity: User.self, viewContext: viewContext)
        }
    }
}
