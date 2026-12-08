//
//  Persistence.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 3/6/25.
//

import CoreData

// Persintence:
// Este es el que enlaza el Modelo de Core Data con el codigo.
// Aqui se inicializa todo lo que tiene que ver con Core Data.
// Desde este struct Persintence, es que se accede a Core Data.

struct PersistenceController {
    
    // Solo debe existir una sola instancia del contenedor.
    static let shared = PersistenceController()

    // Contenedor de Core Data.
    let container: NSPersistentContainer

    // inMemory: false (default): Guarda datos reales en disco (uso normal).
    // inMemory: true: Solo usa memoria temporal (ideal para tests o previews).
    init(inMemory: Bool = false) {
        
        container = NSPersistentContainer(name: CDConstants.containerName)
        
        if inMemory {
            //container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
            container.persistentStoreDescriptions.first?.type = NSInMemoryStoreType // solo guardar en RAM
        }
        
        // Inicializa el contenedor y carga el contenido de Core Data
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            if let error = error as NSError? {
                // Replace this implementation with code to handle the error appropriately.
                // fatalError() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.

                /*
                 Typical reasons for an error here include:
                 * The parent directory does not exist, cannot be created, or disallows writing.
                 * The persistent store is not accessible, due to permissions or data protection when the device is locked.
                 * The device is out of space.
                 * The store could not be migrated to the current model version.
                 Check the error message to determine what the actual problem was.
                 */
                
                //TODO: Manejar el error y mostrar mensaje.
                fatalError("*** FATAL CONTROLADO: Unable to load persistent stores: \(error.localizedDescription). UserInfo: \(error.userInfo)")
            }
        })
        
        // Cuando se crea un Core Data Model y se crea un Persistence Container enlazado al modelo,
        // Se va a crear una propiedad llamada viewContext.
        // Este viewContext es la propiedad con la que se va a interactuar en toda la aplicacion para usar para manejar datos.
        
        /*
         Automatically merges changes saved by other contexts that share
         the same persistent store coordinator into the viewContext.

         This keeps the main context synchronized with changes persisted
         from background contexts without requiring manual merges.
         */
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
}
