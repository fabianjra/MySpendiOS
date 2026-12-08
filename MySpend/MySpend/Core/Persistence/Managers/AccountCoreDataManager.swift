//
//  AccountCoreDataManager.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 4/7/25.
//

import CoreData

/**
 `AccountCoreDataManager` is responsible for managing Core Data storage and handling all data-related operations throughout the app.
 It serves as a bridge between Core Data and the user interface.

 - Authors: Fabian Rodriguez
 - Version: 1.0
 */
struct AccountCoreDataManager {
    
    private let viewContext: NSManagedObjectContext // Main queue, UI.
    private let bgContext: NSManagedObjectContext // Private queue, background thread.
    
    /**
     Background context for heavy reads / batch ops.
     -----------------------------------------------------------
     • `newBackgroundContext()` → crea un NSManagedObjectContext de tipo `.privateQueueConcurrencyType` asociado al mismo persistent store que `viewContext`.
     • mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
     -----------------------------------------------------
     Cuando este contexto guarda y el store ya tiene cambios procedentes de otro contexto (por ejemplo, viewContext),
     se resuelve el conflicto **propiedad por propiedad**, ganando el valor que este contexto intenta guardar ("lo mío pisa lo del store").
     
     ✓ Útil para contextos que generan o actualizan registros en lote donde asumimos que su información es la más reciente o prioritaria.
     ✱ Si se prefiere lo contrario (mantener lo que esté en disco y descartar lo de este contexto) se usa: `NSMergeByPropertyStoreTrumpMergePolicy`.
     */
    init(_ viewContext: NSManagedObjectContext, container: NSPersistentContainer = PersistenceController.shared.container) {
        self.viewContext = viewContext
    
        //TODO: Por utilizar, para llamados y saves.
        let background = container.newBackgroundContext()
        background.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        self.bgContext = background
    }
    
    private typealias predicate = CDConstants.Predicate
    
    // MARK: READ

    func fetchAll(predicateFormat: String = "",
                  predicateArgs: [Any] = []) async throws -> [AccountModel] {
        
        try await viewContext.perform {
            let entities = try CoreDataUtilities.fetchAll(Account.self,
                                                          predicateFormat: predicateFormat,
                                                          predicateArgs: predicateArgs,
                                                          viewContext: viewContext)
            return entities.map { AccountModel($0) }
        }
    }
    
    
    // MARK: CREATE / UPDATE
    
    func create(_ model: AccountModel) async throws {
        try await viewContext.perform {
            let entity = Account(context: viewContext)
            
            // Shared attributes (Abstract class):
            let now = Date.now
            entity.dateCreated = now
            entity.dateModified = now
            entity.id = model.id
            
            // Entity-specific Attributes
            entity.currencyCode = model.currencyCode
            entity.icon = model.icon
            entity.name = model.name
            
            try viewContext.save()
        }
    }
    
    func update(_ model: AccountModel) async throws {
        try await viewContext.perform {
            guard let entity = try CoreDataUtilities.fetch(byID: model.id.uuidString,
                                                           entity: Account.self,
                                                           viewContextArg: viewContext) else {
                throw CDError.notFoundUpdate(entity: Account.entityName)
            }
            
            // Shared attributes (Abstract class):
            entity.dateModified = .now
            
            // Entity-specific Attributes
            entity.currencyCode = model.currencyCode
            entity.icon = model.icon
            entity.name = model.name
            
            try viewContext.save()
        }
    }

    
    // MARK: DELETE
    
    func delete(_ model: AccountModel) async throws {
        try await viewContext.perform {
            try CoreDataUtilities.delete(byID: model.id.uuidString, entity: Account.self, viewContext: viewContext)
        }
    }
    
    /// No used at this moment.
    private func delete(at offsets: IndexSet, from items: [AccountModel]) async throws {
        for offset in offsets {
            let model = items[offset]
            try await delete(model)
        }
    }
    
    
    // MARK: SHARED
    
    /**
     Fetches the total count of `Account` entities that are stored in CoreData.
     
     - Parameters:
        - predicateFormat: Predicates usted. isActive -> True by default.
        - predicateArgs: Value for the predicates.
     
     - Returns: Int count of all accounts entities stored.
     - Throws: Any error thrown by `CoreDataUtilities.fetchAllCount(_:)`.
     - Date: Jul 2025
     */
    func fetchAllCount(predicateFormat: String = "",
                       predicateArgs: [Any] = []) async throws -> Int {
        try await viewContext.perform {
            let result = try CoreDataUtilities.fetchAllCount(Account.self,
                                                             predicateFormat: predicateFormat,
                                                             predicateArgs: predicateArgs,
                                                             viewContext: viewContext)
            return result
        }
    }
    
    /**
     Returns the `Account` Core Data entity matching the given `AccountModel`,
     Creating and inserting a new one when none is found.
     
     Workflow:
     1. Calls `AccountManager.fetch(_:viewContextArg:)` to look up an existing `Account` whose **id** matches `model.id`.
     2. If the entity exists, it is returned as-is.
     3. If no match is found, a brand-new `Account` is created via
     `CoreDataUtilities.createAccountEntity(from:viewContext:)` and returned.
     
     - Parameters:
        - model: The `AccountModel` containing the identifier and field values to search for—or to seed a new entity with.
        - viewContextArg: The `NSManagedObjectContext` in which the lookup/insertion is performed.
     
     - Returns: A managed `Account` object residing in `viewContextArg`.
     - Throws: Rethrows any error raised by `AccountManager.fetch`.
     - Date: Jul 2025
     */
    static func resolve(from model: AccountModel, viewContextArg: NSManagedObjectContext) throws -> Account {
        if let entity = try CoreDataUtilities.fetch(byID: model.id.uuidString,
                                                    entity: Account.self,
                                                    viewContextArg: viewContextArg) {
            return entity
        }
        
        //TODO: Deberia lanzar error en lugar de crear un nuevo objeto, ya que podria provocar inconsistencias.
        let entity = createAccountEntity(from: model, viewContext: viewContextArg)
        return entity
    }
    
    private static func createAccountEntity(from model: AccountModel, viewContext: NSManagedObjectContext) -> Account {
        let entity = Account(context: viewContext)
        entity.dateCreated   = model.dateCreated
        entity.dateModified  = model.dateModified
        entity.id            = model.id
        
        entity.icon          = model.icon
        entity.name          = model.name
        entity.currencyCode  = model.currencyCode
        
        //viewContext.processPendingChanges() // No se deben procesar porque se encuentra dentro de un llamado "perform"
        return entity
    }
}
