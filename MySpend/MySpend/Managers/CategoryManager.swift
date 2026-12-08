//
//  CategoryManager.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 22/10/26.
//

import CoreData
import Combine

@MainActor
@Observable
final class CategoryManager {
    
    private let coreDataManager: CategoryCoreDataManager
    private var categories: [CategoryModel] = []
    
    
    // MARK: OBSERVABLES
    
    private var observer: AnyCancellable?
    private let viewContext: NSManagedObjectContext
    
    init(viewContext: NSManagedObjectContext, coreDataObserver: CoreDataObserver) {
        self.viewContext = viewContext
        self.coreDataManager = CategoryCoreDataManager(viewContext)
        
        Task {
            await refreshCategories()
        }
        
        observer = coreDataObserver.changes
            .filter { $0.contains(Category.entityName) }
            .sink { [weak self] _ in
                Task { @MainActor in
                    await self?.refreshCategories()
                }
            }
    }
    
    private func refreshCategories() async {
        do {
            categories = try await coreDataManager.fetchAll()
        } catch {
            Logger.exception(error, type: .CoreData)
        }
    }
    
    
    // MARK: ORDENAMIENTO
    
    var sortedCategories: [CategoryModel] {
        categories.sortedCategories(by: sortSelection)
    }
    
    var sortSelection = UserDefaultsManager.sortCategories {
        didSet { UserDefaultsManager.sortCategories = sortSelection }
    }
    
    func resetSort() {
        sortSelection = CategorySortConfiguration()
    }
}


// MARK: CRUD

extension CategoryManager {
    
    func create(_ category: CategoryModel) async -> ToastResponse? {
        if category.name.isEmptyOrWhiteSpace {
            return ToastResponse(.inputNameRequired, .error)
        }
        
        do {
            try await coreDataManager.create(category)
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    func update(_ category: CategoryModel) async -> ToastResponse? {
        if category.name.isEmptyOrWhiteSpace {
            return ToastResponse(.inputNameRequired, .error)
        }
        
        do {
            try await coreDataManager.update(category)
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    func delete(_ category: CategoryModel) async -> ToastResponse? {
        do {
            try await coreDataManager.delete(category)
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    func delete(_ selectedCategories: Set<CategoryModel>) async -> ToastResponse? {
        do {
            for item in selectedCategories {
                try await coreDataManager.delete(item)
            }
            
            return nil
        } catch {
            Logger.exception(error)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
}
