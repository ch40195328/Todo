import Foundation
import SwiftData

/// Every persistence model the store holds. Later iterations add their records here (a shared change).
enum PersistenceSchema {
    static func schema() -> Schema {
        Schema([
            SprintScheduleRecord.self,
            BucketRecord.self,
            BucketCatalogStateRecord.self,
            TaskRecord.self,
            WrapUpCardRecord.self,
        ])
    }
}
