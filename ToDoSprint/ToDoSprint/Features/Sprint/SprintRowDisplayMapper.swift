import Foundation

/// Rows in My Sprint (`.mySprint`) and in the Add tasks picker (`.picker`): badge-free meta line, carried text,
/// done button state per placement (SP UX 3.2 to 3.4, BT AC-42, SP AC-52, AC-65). Track 2 owns this file.
/// Iteration 2 stub: returns the shared base row until Track 2 fills it.
enum SprintRowDisplayMapper {
    static func display(
        for placedTask: PlacedTask,
        today: CalendarDay,
        context: TaskRowContext,
        locale: Locale
    ) -> TaskRowDisplay {
        TaskRowDisplayMapper.baseDisplay(for: placedTask, today: today, context: context, locale: locale)
    }
}
