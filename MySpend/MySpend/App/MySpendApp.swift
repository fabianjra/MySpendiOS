//
//  MySpendApp.swift
//  MySpend
//
//  Created by Fabian Rodriguez on 3/6/25.
//

import SwiftUI
//import Firebase

//Resolve warning: [GoogleUtilities/AppDelegateSwizzler][I-SWZ001014] App Delegate does not conform to UIApplicationDelegate protocol.
//It is not a good idea to go back to AppDelegate.

//class AppDelegate: NSObject, UIApplicationDelegate {
//    func application(_ application: UIApplication,
//                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
//        FirebaseApp.configure()
//        return true
//    }
//}

@main
struct MySpendApp: App {
    // FIREBASE CONFIGURATION:
    
    //Evitar error que no permite cargar Firebase:
    //@StateObject var dataManager = DataManager() //Class for get, add and delete from Firestore.
    
    // register app delegate for Firebase setup
    //@UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    
    //Se agrega la dependencia de Firebase aqui, ya que este archivo realiza la misma funcion que en el AppDelegate.
    //init() {
        //FirebaseConfiguration.shared.setLoggerLevel(.min) //Evitar mensajes de firebase innecesarios.
        //FirebaseApp.configure()
    //}

    private let persistenceController = PersistenceController.shared
    private let coreDataObserver: CoreDataObserver
    
    @State private var userManager: UserManager
    @State private var accountManager: AccountManager
    @State private var categoryManager: CategoryManager
    @State private var transactionManager: TransactionManager
    
    init() {
        let viewContext = PersistenceController.shared.container.viewContext
        let observer = CoreDataObserver(viewContext: viewContext)
        
        self.coreDataObserver = observer
        
        _userManager = State(initialValue: UserManager(viewContext: viewContext, coreDataObserver: observer))
        _accountManager = State(initialValue: AccountManager(viewContext: viewContext, coreDataObserver: observer))
        _categoryManager = State(initialValue: CategoryManager(viewContext: viewContext, coreDataObserver: observer))
        _transactionManager = State(initialValue: TransactionManager(viewContext: viewContext, coreDataObserver: observer))
    }
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environment(userManager)
                .environment(transactionManager)
                .environment(accountManager)
                .environment(categoryManager)
            
            //.environmentObject(dataManager) //Class for get, add and delete from Firestore.
        }
    }
}
