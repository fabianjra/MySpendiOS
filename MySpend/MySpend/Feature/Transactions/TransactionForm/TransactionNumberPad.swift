//
//  TransactionNumberPad.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 3/11/26.
//

import SwiftUI

struct TransactionNumberPad: View {
    
    var showDelete = false
    
    let onDigit: (String) -> Void
    let onDecimal: () -> Void
    let onErase: () -> Void
    let onClear: () -> Void
    let onConfirm: () -> Void
    var onDelete: (() -> Void)? = nil

    private let rows = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"]
    ]
    
    private let actionButtonHeight: CGFloat = 35
    
    @State private var eraseTask: Task<Void, Never>?
    @State private var isErasing = false

    var body: some View {
        VStack {

            ForEach(rows, id: \.self) { row in
                HStack {
                    ForEach(row, id: \.self) { digit in
                        numberButton(digit)
                    }
                }
            }

            HStack {
                
                Button {
                    onDecimal()
                } label: {
                    Text(CurrencyConstant.localDecimalSeparator)
                        .modifier(NumberPadButtonStyle())
                }
                .buttonStyle(.plain)
                
                
                numberButton(Int.zero.description)
                
                
                Image(systemName: ConstantSystemImage.padDelete)
                    .modifier(NumberPadButtonStyle())
                    .onLongPressGesture(minimumDuration: 0, maximumDistance: 50, pressing: { pressing in
                        if pressing {
                            startErasing()
                        } else {
                            stopErasing()
                        }
                    }, perform: {})
                    .simultaneousGesture(
                        TapGesture().onEnded {
                            if !isErasing {
                                onErase()
                            }
                            isErasing = false
                        }
                    )
            }

            HStack {
                
                if let onDelete {
                    Button(action: onDelete) {
                        Text(.alertOptionDelete)
                            .frame(maxWidth: .infinity)
                            .frame(height: actionButtonHeight)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.alert)
                }
                    
                
                Button(action: onClear) {
                    Label(.selectorClear, systemImage: ConstantSystemImage.padClear)
                        .frame(maxWidth: .infinity)
                        .frame(height: actionButtonHeight)
                }
                .buttonStyle(.glass)

                
                Button(action: onConfirm) {
                    Label(.buttonSave, systemImage: ConstantSystemImage.checkmark)
                        .frame(maxWidth: .infinity)
                        .frame(height: actionButtonHeight)
                }
                .buttonStyle(.glassProminent)
            }
        }
        .onDisappear {
            stopErasing()
        }
    }

    private func numberButton(_ digit: String) -> some View {
        Button {
            onDigit(digit)
        } label: {
            Text(digit)
                .modifier(NumberPadButtonStyle(font: .title.bold()))
        }
        .buttonStyle(.plain)
    }
    
    private struct NumberPadButtonStyle: ViewModifier {
        var font = Font.title2
        let numberButtonHeight: CGFloat = 50.0
        
        func body(content: Content) -> some View {
            content
                .font(font)
                .frame(maxWidth: .infinity)
                .frame(height: numberButtonHeight)
                .contentShape(Rectangle())
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
        }
    }
    
    //@MainActor
    private func startErasing() {
        guard eraseTask == nil else { return }

        isErasing = false

        eraseTask = Task {
            try? await Task.sleep(for: .milliseconds(400))

            guard !Task.isCancelled else { return }

            isErasing = true

            while !Task.isCancelled {
                onErase()
                try? await Task.sleep(for: .milliseconds(80))
            }
        }
    }

    //@MainActor
    private func stopErasing() {
        eraseTask?.cancel()
        eraseTask = nil
    }
}

#Preview(Previews.localeES_CR) {
    
    @Previewable @State var valor = ""
    
    Text(valor)
    
    TransactionNumberPad { item in
        
    } onDecimal: {
        
    } onErase: {
        
    } onClear: {
        
    } onConfirm: {
        
    }
    .environment(\.locale, .init(identifier: Previews.localeES_CR))
}

#Preview(Previews.localeEN) {
    TransactionNumberPad { item in
        
    } onDecimal: {
        
    } onErase: {
        
    } onClear: {
        
    } onConfirm: {
        
    } onDelete: {
        
    }
    .environment(\.locale, .init(identifier: Previews.localeEN))
}
