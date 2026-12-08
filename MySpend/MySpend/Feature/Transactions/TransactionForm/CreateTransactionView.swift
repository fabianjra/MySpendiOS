//
//  CreateTransactionView.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 4/11/26.
//

import SwiftUI

struct CreateTransactionView: View {
    
    @Environment(\.dismiss) private var dismiss
    @Environment(TransactionManager.self) private var manager
    
    var selectedDate: Date
    
    @State private var transaction: TransactionModel
    @State private var amountString = ""
    @State private var type = CategoryType.expense
    
    @State private var toastResponse: ToastResponse?
    
    init(selectedDate: Date) {
        self.selectedDate = selectedDate
        _transaction = State(initialValue: TransactionModel(dateTransaction: selectedDate))
    }
    
    var body: some View {
        TransactionForm(transaction: $transaction, type: $type, amountString: $amountString) {
            
            Task {
                guard let amount = amountString.amountToDecimal, amount >= .zero else {
                    toastResponse = ToastResponse(.responseErrorInvalidAmount, .error)
                    return
                }
                
                transaction.amount = amount
                toastResponse = await manager.create(transaction)
                
                if toastResponse?.type != .error {
                    dismiss()
                }
            }
        }
        .navigationTitle(.transactionCreateTitle)
        .navigationBarTitleDisplayMode(.inline)
        
        .toolbar {
            ToolbarItem(placement: .destructiveAction) {
                Button(role: .cancel) {
                    dismiss()
                }
            }
        }
        
        .background {
            Color.backgroundGradient
                .ignoresSafeArea(.container, edges: .all)
                .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        
        .toast($toastResponse)
    }
}

#Preview(Previews.localeES) {
    
    @Previewable @State var transactionManager = {
        let viewContext = MockDataType.normal.viewContext
        let observer = CoreDataObserver(viewContext: viewContext)
        return TransactionManager(viewContext: viewContext, coreDataObserver: observer)
    }()
    
    @Previewable @State var accountManager = {
        let viewContext = MockDataType.normal.viewContext
        let observer = CoreDataObserver(viewContext: viewContext)
        return AccountManager(viewContext: viewContext, coreDataObserver: observer)
    }()
    
    @Previewable @State var categoryManager = {
        let viewContext = MockDataType.normal.viewContext
        let observer = CoreDataObserver(viewContext: viewContext)
        return CategoryManager(viewContext: viewContext, coreDataObserver: observer)
    }()
    
    @Previewable @State var currencyManager = CurrencyManager.shared
    @Previewable @State var selectedDate = Date.now
    
    NavigationStack {
        CreateTransactionView(selectedDate: selectedDate)
    }
    .environment(transactionManager)
    .environment(accountManager)
    .environment(categoryManager)
    .environment(currencyManager)
    .environment(\.locale, .init(identifier: Previews.localeES))
}
