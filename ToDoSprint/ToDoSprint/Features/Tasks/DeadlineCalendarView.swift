import SwiftUI
import UIKit

/// The system calendar (`UICalendarView`, single date) for the S-05 deadline section.
/// No day is selected until the user taps one (D-15 A); days before `lowerBound` are unavailable
/// and read as dimmed by VoiceOver (AC-24). Gregorian, so it matches `CalendarDay`; the locale
/// follows the ViewModel's.
struct DeadlineCalendarView: UIViewRepresentable {
    let selectedDay: CalendarDay?
    let lowerBound: CalendarDay?
    let locale: Locale
    let onSelect: @MainActor (CalendarDay) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelect: onSelect)
    }

    func makeUIView(context: Context) -> UICalendarView {
        let view = UICalendarView()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        calendar.timeZone = .autoupdatingCurrent
        view.calendar = calendar
        view.locale = locale
        view.selectionBehavior = UICalendarSelectionSingleDate(delegate: context.coordinator)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        if let selectedDay {
            view.visibleDateComponents = Self.components(for: selectedDay)
        }
        updateUIView(view, context: context)
        return view
    }

    func updateUIView(_ view: UICalendarView, context: Context) {
        context.coordinator.onSelect = onSelect
        if let lowerBound, let start = view.calendar.date(from: Self.components(for: lowerBound)),
           view.availableDateRange.start != start {
            view.availableDateRange = DateInterval(start: start, end: .distantFuture)
        }
        guard let selection = view.selectionBehavior as? UICalendarSelectionSingleDate else { return }
        let wanted = selectedDay.map(Self.components(for:))
        if Self.day(from: selection.selectedDate) != selectedDay {
            selection.setSelected(wanted, animated: false)
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UICalendarView, context: Context) -> CGSize? {
        let width = proposal.width ?? 320
        let fitted = uiView.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        return CGSize(width: width, height: fitted.height)
    }

    private static func components(for day: CalendarDay) -> DateComponents {
        DateComponents(year: day.year, month: day.month, day: day.day)
    }

    fileprivate static func day(from components: DateComponents?) -> CalendarDay? {
        guard let year = components?.year, let month = components?.month, let day = components?.day else {
            return nil
        }
        return CalendarDay(year: year, month: month, day: day)
    }

    @MainActor
    final class Coordinator: NSObject, UICalendarSelectionSingleDateDelegate {
        var onSelect: @MainActor (CalendarDay) -> Void

        init(onSelect: @escaping @MainActor (CalendarDay) -> Void) {
            self.onSelect = onSelect
        }

        func dateSelection(_ selection: UICalendarSelectionSingleDate, didSelectDate dateComponents: DateComponents?) {
            guard let day = DeadlineCalendarView.day(from: dateComponents) else { return }
            onSelect(day)
        }
    }
}
