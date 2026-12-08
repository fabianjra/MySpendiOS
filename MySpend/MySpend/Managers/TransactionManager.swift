//
//  TransactionManager.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 28/10/26.
//

import CoreData
import Combine

@MainActor
@Observable
final class TransactionManager {

    private let coreDataManager: TransactionCoreDataManager
    private var transactions: [TransactionModel] = []
    
    
    // MARK: - OBSERVABLES
    
    private var observer: AnyCancellable?
    private let viewContext: NSManagedObjectContext
    
    init(viewContext: NSManagedObjectContext, coreDataObserver: CoreDataObserver) {
        self.viewContext = viewContext
        self.coreDataManager = TransactionCoreDataManager(viewContext)
        
        Task {
            await refreshTransactions()
        }
        
        /**
         TransactionModel contiene información de las relaciones con CategoryModel y AccountModel.

         Cuando se modifica el nombre de una categoría:
         1. Core Data actualiza la entidad Category.
         2. CoreDataObserver publica el cambio de Category.
         3. TransactionManager recibe el evento.
         4. refreshTransactions() vuelve a construir los modelos con el nombre actualizado.
         
         Lo mismo ocurrirá cuando se modifique una cuenta.
         
         La función isDisjoint(with:) comprueba si dos colecciones no tienen elementos en común.
         Al negarla con !, permites continuar cuando cambie cualquiera de las tres entidades.
         */
        observer = coreDataObserver.changes
            .filter { entityNames in
                !entityNames.isDisjoint(with: [Transaction.entityName, Category.entityName, Account.entityName])
            }
            .sink { [weak self] _ in
                Task { @MainActor in
                    await self?.refreshTransactions()
                }
            }
    }
    
    /**
     Creates an AccountManager using the application's default Core Data context.
     
     This convenience initializer delegates to the designated initializer,
     automatically providing the context returned by `CoreDataUtilities.getViewContext`.
     
     Used internally to initialize the shared instance without requiring an explicit context.
     */
//    private convenience init() {
//        self.init(viewContext: CoreDataUtilities.getViewContext)
//    }
    
    private func refreshTransactions() async {
        do {
            transactions = try await coreDataManager.fetchAll()
        } catch {
            Logger.exception(error, type: .CoreData)
        }
    }
    
    /**
     Cuando se lleguen a implementar guardados desde otros contextos (backgroundViewContext), se deben escchar los cambios
     mediante un observador de merge hacia el padre:
     
     private var viewContextMergeObserver: AnyCancellable?
     
     viewContextMergeObserver = NotificationCenter.default
         .publisher(for: .NSManagedObjectContextDidMergeChangesObjectIDs, object: viewContext)
         .debounce(for: .milliseconds(100), scheduler: RunLoop.main)
         .sink { [weak self] _ in
             Task { @MainActor in
                 await self?.refreshTransactions()
             }
         }
     
     Importante: el evento de merge no equivale necesariamente a un nuevo guardado del viewContext; indica que ese contexto incorporó cambios externos. No es necesario agregar este observador si tus operaciones actuales siempre se guardan directamente en viewContext.
     */
//    private func startObserveViewContextChanges() {
//        guard viewContextObserver == nil else { return }
//        
//        viewContextObserver = NotificationCenter.default
//            //.publisher(for: .NSManagedObjectContextObjectsDidChange, object: viewContext)
//            .publisher(for: .NSManagedObjectContextDidSave, object: viewContext) //Escucha solamente cambios que se guardan.
//            .debounce(for: .milliseconds(100), scheduler: RunLoop.main)
//            .sink { [weak self] _ in
//                
//                Task { @MainActor in
//                    await self?.refreshTransactions()
//                }
//            }
//    }
    
    
    // MARK: - ORDENAMIENTO
    
    var sortSelection = UserDefaultsManager.sorTransactions {
        didSet { UserDefaultsManager.sorTransactions = sortSelection }
    }
    
    func resetSort() {
        sortSelection = TransactionSortConfiguration()
    }
    
    
    // MARK: - FILTROS
    
    var isFilterActive = UserDefaultsManager.isFilterActive {
        didSet { UserDefaultsManager.isFilterActive = isFilterActive }
    }

    var showOnlyFavorites: Bool = false
    
    /**
     El orden de las operaciones es importante:
     1. Filtrar por fecha: obtiene únicamente las transacciones del período seleccionado.
     2. Filtrar por cuentas: cuando el filtro está activo, conserva las transacciones asociadas a los identificadores seleccionados.
     3. Ordenar: ordena únicamente las transacciones que pasaron ambos filtros.
     
     TODO: Optimize performance for large datasets by moving filtering and sorting
     to Core Data using NSFetchRequest, NSPredicate, and NSSortDescriptor.
     
     This will avoid loading and processing all transactions in memory.
     */
    func filteredAndSortedTransactions(by dateTimeInterval: DateTimeInterval, selectedDate: Date, accountIDs: Set<UUID>) -> [TransactionModel] {

        let filteredByDate = transactions.filteredTransactions(by: dateTimeInterval, selectedDate: selectedDate)
        let filteredByAccount = isFilterActive ? filteredByDate.filter { accountIDs.contains($0.account.id) } : filteredByDate
        let filteredByFavorites = isFilterActive && showOnlyFavorites ? filteredByAccount.filter(\.favorite) : filteredByAccount

        return filteredByFavorites.sortedTransactions(by: sortSelection)
    }
}


// MARK: - CRUD

extension TransactionManager {
    
    func create(_ transaction: TransactionModel) async -> ToastResponse? {
        //Validar si se puede utilizar el category como opcional en el modelo de transactionModel.
        //Asi se setea luego a null, cuando cambie la seleccion y asi se valida directamente con category en nil.
        if transaction.category.name.isEmptyOrWhiteSpace {
            return ToastResponse(.transactionInputCategoryRequired, .error)
        }
        
        if transaction.account.name.isEmptyOrWhiteSpace {
            return ToastResponse(.transactionInputAccountRequired, .error)
        }

        do {
            try await coreDataManager.create(transaction)
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    func update(_ transaction: TransactionModel) async -> ToastResponse? {
        if transaction.category.name.isEmptyOrWhiteSpace {
            return ToastResponse(.transactionInputCategoryRequired, .error)
        }
        
        if transaction.account.name.isEmptyOrWhiteSpace {
            return ToastResponse(.transactionInputAccountRequired, .error)
        }
        
        do {
            try await coreDataManager.update(transaction)
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    func delete(_ transaction: TransactionModel) async -> ToastResponse? {
        do {
            try await coreDataManager.delete(transaction)
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    func delete(_ selectedTransactions: Set<TransactionModel>) async -> ToastResponse? {
        do {
            for item in selectedTransactions {
                try await coreDataManager.delete(item)
            }
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
}


// MARK: - FAVORITE

extension TransactionManager {
    
    func favorite(_ model: TransactionModel) async -> ToastResponse? {
        do {
            try await coreDataManager.updateFavorite(model)
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    /*
     Si solamente hay una transacción seleccionada, hace un Toggle para cambiar su estado de favorito.
     Si hay varias transacciones seleccionadas, entonces marca todas como favoritas.
     */
    func favorite(_ selectedTransactions: Set<TransactionModel>, newState: Bool) async -> ToastResponse? {
        do {
            if selectedTransactions.count == 1 {
                
                if let selectedTransaction = selectedTransactions.first {
                    try await TransactionCoreDataManager(viewContext).updateFavorite(selectedTransaction, newState: newState)
                }
                
            } else {
                try await TransactionCoreDataManager(viewContext).favoriteMultiple(Array(selectedTransactions), newState: newState)
            }
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
}
