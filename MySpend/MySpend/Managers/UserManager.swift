//
//  UserManager.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 5/12/26.
//

import CoreData
import Combine

@MainActor
@Observable
final class UserManager {
    
    private let coreDataManager: UserCoreDataManager
    private var users: [UserModel] = []
 
    
    // MARK: - OBSERVABLES
    
    private var observer: AnyCancellable?
    private let viewContext: NSManagedObjectContext
    
    init(viewContext: NSManagedObjectContext, coreDataObserver: CoreDataObserver) {
        self.viewContext = viewContext
        self.coreDataManager = UserCoreDataManager(viewContext)
        
        Task {
            await refreshUsers()
        }
        
        observer = coreDataObserver.changes
            .filter { $0.contains(User.entityName) }
            .sink { [weak self] _ in
                Task { @MainActor in
                    await self?.refreshUsers()
                }
            }
        
    }
    
    private func refreshUsers() async {
        do {
            users = try await coreDataManager.fetchAll()
        } catch {
            Logger.exception(error, type: .CoreData)
        }
    }
}


// MARK: - CRUD

extension UserManager {
    
    func create(_ user: UserModel) async -> ToastResponse? {
        if user.name.isEmptyOrWhiteSpace {
            return ToastResponse(.inputNameRequired, .error)
        }

        do {
            try await coreDataManager.create(user)
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    func update(_ user: UserModel) async -> ToastResponse? {
        if user.name.isEmptyOrWhiteSpace {
            return ToastResponse(.inputNameRequired, .error)
        }
        
        do {
            try await coreDataManager.update(user)
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    func delete(_ user: UserModel) async -> ToastResponse? {
        do {
            try await coreDataManager.delete(user)
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
}
