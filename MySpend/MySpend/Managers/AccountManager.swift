//
//  AccountManager.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 7/8/26.
//

import CoreData
import Combine

@MainActor
@Observable
final class AccountManager {
    
    private let coreDataManager: AccountCoreDataManager
    private var accounts: [AccountModel] = []
    var accountsCount: Int { accounts.count }
    
    
    // MARK: OBSERVABLES
    
    private var observer: AnyCancellable?
    private let viewContext: NSManagedObjectContext
    
    init(viewContext: NSManagedObjectContext, coreDataObserver: CoreDataObserver) {
        self.viewContext = viewContext
        self.coreDataManager = AccountCoreDataManager(viewContext)
        
        Task {
            await refreshAccounts()
        }
        
        observer = coreDataObserver.changes
            .filter { $0.contains(Account.entityName) }
            .sink { [weak self] _ in
                Task { @MainActor in
                    await self?.refreshAccounts()
                }
            }
    }
    
    private func refreshAccounts() async {
        do {
            accounts = try await coreDataManager.fetchAll()
            
            updateDefaultAccount()
            cleanSelectedAccountsToFilter()
        } catch {
            Logger.exception(error, type: .CoreData)
        }
    }
    
    
    // MARK: DEFAULT ACCOUNT
    
    var selectedAccountsToFilterByID = UserDefaultsManager.selectedAccountsFilter {
        didSet { UserDefaultsManager.selectedAccountsFilter = selectedAccountsToFilterByID }
    }
    
    /// Se encarga de setear la cuenta seleccionada por defecto
    func setDefaultAccount(by account: AccountModel) {
        defaultAccountID = account.id.uuidString
    }
    
    /// Cualquiera puede leer su valor, pero solo el código dentro de la misma clase o archivo puede modificarlo.
    private(set) var defaultAccount: AccountModel?
    
    private var defaultAccountID = UserDefaultsManager.defaultAccountID {
        didSet {
            UserDefaultsManager.defaultAccountID = defaultAccountID
            updateDefaultAccount()
        }
    }
    
    private func updateDefaultAccount() {
        guard !defaultAccountID.isEmptyOrWhiteSpace else {
            defaultAccount = nil
            return
        }
        
        defaultAccount = accounts.first {
            $0.id.uuidString == defaultAccountID
        }
    }
    
    
    // MARK: ORDENAMIENTO
    
    var sortedAccounts: [AccountModel] {
        accounts.sortedAccounts(by: sortSelection)
    }
    
    var sortSelection = UserDefaultsManager.sortAccounts {
        didSet { UserDefaultsManager.sortAccounts = sortSelection }
    }
    
    func resetSort() {
        sortSelection = AccountSortConfiguration()
    }
    
    
    // MARK: FILTROS
    
    func toggleAccountToFilter(_ account: AccountModel) {
        if selectedAccountsToFilterByID.contains(account.id) {
            selectedAccountsToFilterByID.remove(account.id)
        } else {
            selectedAccountsToFilterByID.insert(account.id)
        }
    }
    
    /// Limpia las cuentas que podrian haber sido eliminadas del UserDefaults.
    private func cleanSelectedAccountsToFilter() {
        let availableIDs = Set(accounts.map(\.id))
        selectedAccountsToFilterByID.formIntersection(availableIDs)
    }
    
    func restoreSelectedAccountsToFilter() {
        selectedAccountsToFilterByID = Set(accounts.map(\.id))
    }
}


// MARK: CRUD

extension AccountManager {
    
    func create(_ account: AccountModel, isDefault: Bool) async -> ToastResponse? {
        if account.name.isEmptyOrWhiteSpace {
            return ToastResponse(.inputNameRequired, .error)
        }
        
        do {
            try await coreDataManager.create(account)
            selectedAccountsToFilterByID.insert(account.id)
            
            if isDefault {
                setDefaultAccount(by: account)
            }
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    func update(_ account: AccountModel, isDefault: Bool) async -> ToastResponse? {
        if account.name.isEmptyOrWhiteSpace {
            return ToastResponse(.inputNameRequired, .error)
        }
        
        do {
            try await coreDataManager.update(account)
            
            if isDefault {
                setDefaultAccount(by: account)
            }
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    func delete(_ account: AccountModel) async -> ToastResponse? {
        do {
            try await coreDataManager.delete(account)
            
            return nil
        } catch {
            Logger.exception(error, type: .CoreData)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
    
    func delete(_ selectedAccounts: Set<AccountModel>) async -> ToastResponse? {
        do {
            for item in selectedAccounts {
                try await coreDataManager.delete(item)
            }
            
            return nil
        } catch {
            Logger.exception(error)
            return ToastResponse(LocalizedStringResource(stringLiteral: error.localizedDescription), .error)
        }
    }
}
