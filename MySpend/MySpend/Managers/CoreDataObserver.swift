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
    
    private let changesSubject = PassthroughSubject<Set<String>, Never>()
    
    var changes: AnyPublisher<Set<String>, Never> {
        changesSubject.eraseToAnyPublisher()
    }
    
    private var observer: AnyCancellable?
    
    /**
     Inicializa un observador centralizado para detectar cambios guardados en Core Data.

     - Se suscribe a `NSManagedObjectContextDidSaveObjectIDs` del contexto proporcionado,
       recibiendo notificaciones únicamente cuando se guardan cambios.
     - Identifica los objetos insertados, modificados y eliminados mediante sus
       `NSManagedObjectID`, identificadores internos de Core Data independientes
       de los UUID definidos en los modelos de la aplicación.
     - Obtiene los nombres de las entidades afectadas y los publica mediante
       `changesSubject`, permitiendo que cada manager actualice únicamente
       los datos relacionados con las entidades que observa.
     - No utiliza `debounce`, porque este descarta notificaciones anteriores
       cuando ocurren varios guardados dentro del intervalo configurado,
       lo que podría provocar que algunos managers no reciban cambios relevantes.
     - El procesamiento se realiza en el actor principal mediante `@MainActor`,
       por lo que no se requiere agregar `receive(on:)` para este flujo.
     - La suscripción se conserva mediante `AnyCancellable` y utiliza `[weak self]`
       para evitar una referencia fuerte circular.

     - Important: Cada instancia registra una única suscripción a NotificationCenter.
       Para evitar observadores duplicados, se debe compartir la misma instancia
       de `CoreDataObserver` entre los managers que utilizan el mismo contexto.
     */
    init(viewContext: NSManagedObjectContext) {
        //guard observer == nil else { return } // Evita suscribirse dos veces
        observer = NotificationCenter.default
            .publisher(for: .NSManagedObjectContextDidSaveObjectIDs, object: viewContext)
        //.debounce(for: .milliseconds(100), scheduler: RunLoop.main)
        //.receive(on: DispatchQueue.main) // Redundante: Se puede omitir. Con el debounce sobre RunLoop.main ya garantizas que el sink se ejecute en el hilo principal.
            .sink { [weak self] notification in
                let keys = [
                    NSInsertedObjectIDsKey,
                    NSUpdatedObjectIDsKey,
                    NSDeletedObjectIDsKey
                ]
                
                let entityNames = keys
                    .compactMap { notification.userInfo?[$0] as? Set<NSManagedObjectID> }
                    .flatMap { $0 }
                    .compactMap { $0.entity.name }
                
                self?.changesSubject.send(Set(entityNames))
            }
    }
}
