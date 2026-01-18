/**
 * Created on 2025/12/31
 */
package ohos_app_cangjie_entry.chat
import ohos.base.*
import ohos.component.*
import std.collection.ArrayList

public enum Role <: ToString {
    User | AI
    public func toString() {
        match (this) {
            case User => "user"
            case AI => "assistant"
        }
    }
}

public class GeneralDataSource<T> <: IDataSource<T> {
    var data: ArrayList<T>   //动态数组，实际存储容器的元素
    var listener: Option<DataChangeListener> = None //数据改变监听器

    public init() { this.data = ArrayList<T>() }
    public init(data: Array<T>) { this.data = ArrayList<T>(data) }
    public init(data: ArrayList<T>) { this.data = data }
    public override func totalCount(): Int64 { data.size }
    public override func getData(index: Int64): T { data[index] }
    //注册数据改变监听器
    public override func onRegisterDataChangeListener(
        listener: DataChangeListener) {
        this.listener = listener
    }

    public override func onUnregisterDataChangeListener(
        listener: DataChangeListener) {
        this.listener = None
    }
    //重载[]操作符，支持负数下标
    public operator func [](index: Int64): T {
        data[if (index < 0) {data.size + index} else {index}]
    }
    //通知数据改变监听器，要求重新加载所有数据
    public func notifyChange() {
        if (let Some(x) <- listener) { x.onDataReloaded() }
    }

    public func append(item: T) {
        data.add(item);
        notifyChange()
    }

    public func set(data: ArrayList<T>) {
        this.data = data.clone(); notifyChange()
    }

    public func get(): Array<T> { data.toArray() }

    public func update(index: Int64, item: T) {
        data[index] = item; notifyChange()
    }

    public func clear() {
        data.clear(); notifyChange()
    }

    public func delete(index: Int64) {
        data.remove(at:index);
        notifyChange()
    }
}

public struct Message {
    public Message(public var role:Role, public var content:String,
                   public var reason:String) {}
}