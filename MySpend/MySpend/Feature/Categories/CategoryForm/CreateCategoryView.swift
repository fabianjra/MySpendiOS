//
//  ModifyCategoryView.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 24/10/24.
//

import SwiftUI

struct CreateCategoryView: View {
    
    @Environment(\.dismiss) private var dismiss
    @Environment(CategoryManager.self) private var manager
    
    @Binding var categoryType: CategoryType
    let onCreated: (CategoryModel) -> Void
    
    @State private var category = CategoryModel()
    @State private var toastResponse: ToastResponse?
    
    var body: some View {
        
        CategoryForm(category: $category, type: $categoryType)
        
            .navigationTitle(.categoryCreateTitle)
        //.navigationSubtitle(.categoryCreateSubtitle)
        
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task {
                        category.type = categoryType
                        toastResponse = await manager.create(category)
                        
                        if toastResponse?.type != .error {
                            onCreated(category)
                            dismiss()
                        }
                    }
                } label: {
                    Text(.buttonSave)
                        .padding(.vertical, ConstantViews.paddingButtonVertical)
                        .frame(maxWidth: ConstantFrames.iPadMaxWidth)
                }
                .padding(.horizontal)
                .buttonStyle(.glass)
                .padding(.bottom)
                .disabled(toastResponse != nil)
            }
        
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


#Preview(Previews.localeES_CR) {
    
    @Previewable @State var dependencies = {
        let viewContext = MockDataType.normal.viewContext
        let observer = CoreDataObserver(viewContext: viewContext)
        
        return CategoryManager(viewContext: viewContext, coreDataObserver: observer)
    }()
    
    @Previewable @State var type = CategoryType.expense
    @Previewable @State var createdCategory: CategoryModel?
    
    NavigationStack {
        CreateCategoryView(categoryType: $type) { category in
            createdCategory = category
        }
    }
    .environment(dependencies)
    .environment(\.locale, .init(identifier: Previews.localeES_CR))
}
