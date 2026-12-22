// Thay cho Combine khi chạy XXTouchClient trên Linux.
import Foundation
protocol ObservableObject: AnyObject {}
@propertyWrapper struct Published<Value> { var wrappedValue: Value; init(wrappedValue: Value) { self.wrappedValue = wrappedValue } }
