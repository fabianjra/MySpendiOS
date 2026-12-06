//
//  CoreDataObserver.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 5/12/26.
//


import CoreData
import Combine

@MainActor
final class CoreDataObserver {

    private let changesSubject = PassthroughSubject<Void, Never>()

    var changes: AnyPublisher<Void, Never> {
        changesSubject.eraseToAnyPublisher()
    }

    private var observer: AnyCancellable?

    init(viewContext: NSManagedObjectContext) {
        guard observer == nil else { return } // Evita suscribirse dos veces
        
        observer = NotificationCenter.default
            .publisher(for: .NSManagedObjectContextDidSave, object: viewContext) //Escucha solamente cambios que se guardan.
            .debounce(for: .milliseconds(100), scheduler: RunLoop.main)  // Evita multiples llamados
        //.receive(on: DispatchQueue.main) // Redundante: Se puede omitir. Con el debounce sobre RunLoop.main ya garantizas que el sink se ejecute en el hilo principal.
            .sink { [weak self] _ in
                self?.changesSubject.send()
            }
    }
}
