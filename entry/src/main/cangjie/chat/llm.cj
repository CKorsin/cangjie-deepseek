/**
 * Created on 2026/1/6
 */
package ohos_app_cangjie_entry.chat
import std.core.Duration
import std.core.sleep


//import stdx.encoding.json.*
//import stdx.net.http.*      //net.http包用于实现HTTP通信
//import stdx.net.tls.*       //net.tls包用于进行安全加密的网络通信

// ===== 本地模拟（Demo）结构 =====
public struct MockTurn {
    public MockTurn(
        public let matchText!: String,
        public let reasoning!: String,
        public let answer!: String,

        // 多轮状态
        public let state!: Int64 = -1,
        public let nextState!: Int64 = -1
    ) {}
}

public class LLM {
//    let client: Client //HTTP客户端
    let history = StringBuilder() //用于记录对话上下文

    // 多轮状态机
    var mockState: Int64 = 0

    public LLM(
        let url!: String,
        let key!: String,
        var model!: String,
        let context!: Bool = false,
        let mock!: Bool = false,
        let mockTurns!: Array<MockTurn> = Array<MockTurn>()
    ) {
//        var config = TlsClientConfig()   //Tls客户端配置
//        config.verifyMode = TrustAll     //信任全部连接对象
//        client = ClientBuilder().tlsConfig(config)
//                .readTimeout(Duration.Max).build()
    }

    //改变AI模型
    public func changeModel(model: String) {
        this.model = model
    }

    //将role（角色）和content（内容）按json格式编码为字符串
    func encode(role: Role, content: String) {
//        '{"role":"${role}","content":${JsonString(content)}}'
        "nothing"
    }

    //将role（角色）和message（消息）记入对话上下文
    func record(role: Role, message: String) {
        if (!context) { return }
        let text =
            if (let AI <- role) {',' + encode(role, message) + ','}
            else { encode(role, message) }
        history.append(text)
    }

    // ===== 根据输入匹配预置脚本（支持多轮 state）=====
    func pickMockTurn(input: String): MockTurn {
        // 1) 优先：命中当前 mockState（或 state=-1 表示任意轮）
        for (t in mockTurns) {
            if ((t.state == -1 || t.state == mockState)
                && (input == t.matchText || input.contains(t.matchText))) {
                return t
            }
        }

        // 2) 兜底（matchText 写“默认”或“fallback”都行）
        for (t in mockTurns) {
            if (t.matchText == '默认' || t.matchText == 'fallback') {
                return t
            }
        }

        // 3) 最终兜底（防止数组为空）
        return MockTurn(
            matchText: 'fallback',
            reasoning: '未命中预置脚本，提示如何添加脚本。',
            answer: '（本地演示）没有命中预置回答。请在 demoTurns 里新增 MockTurn(matchText/reasoning/answer/state/nextState)。'
        )
    }

    // ===== 把一段文本按 chunk 流式回调出去=====
    func streamText(
        text: String,
        reason: Bool,
        delay: Duration,
        task: (String, Bool) -> Bool
    ) {
        // 使用 runes() 遍历，确保每次获取的是一个完整的 Unicode 字符（如一个汉字）
        for (c in text.runes()) {
            let slice = c.toString() // 将字符转为字符串片段

            // 将片段回调给 UI 线程
            if (!task(slice, reason)) { return }


            // 如果 delay 太小（如 1ms），密集的 launch 会挤占 UI 线程资源导致卡顿
            if (delay > Duration.Zero) {
                sleep(delay)
            }
        }
    }

    //发送提问（input）给DeepSeek, stream为true意为要求流式对话
    func send(input: String, stream!: Bool = false){
        let message = encode(User, input)
        let content = '{"model":"${model}","messages":'+
                      '[${history}${message}],"stream":${stream}}'
        record(User, input)
//        let request = HttpRequestBuilder()
//            .url(url)
//            .header('Authorization', 'Bearer ${key}')
//            .header('Content-Type', 'application/json')
//            .header('Accept',
//                    if (stream) {'text/event-stream'}
//                    else {'application/json'})
//            .body(content).post().build()
//        return client.send(request)
    }

    //从DeepSeek发回的text（文件）中解析内容
    func parse(text: String, stream!: Bool = true,
               reason!: Bool = false) {
//        let json = JsonValue.fromStr(text).asObject()
//        let choices = json.getFields()['choices'].asArray()
//        // 流式和非流式情况下，这个字段名称不同
//        let key = if (stream) { 'delta' } else { 'message' }
//        let message =
//            choices[0].asObject().getFields()[key].asObject()
//        let value =
//            if (reason) {'reasoning_content'} else {'content'}
//        let content =
//            message.getFields()[value].asString().getValue()
//        return content
    }

    //进行一次与DeepSeek的流式对话
    public func chat(input: String, task: (String, Bool) -> Bool) {
        // ===== 本地模拟模式（不发网络请求）=====
        if (mock) {
            record(User, input)

            let turn = pickMockTurn(input)

            // 推进多轮状态
            if (turn.nextState != -1) {
                mockState = turn.nextState
            }

        // 思考慢一点
        if (!turn.reasoning.isEmpty()) {
            streamText(turn.reasoning, true, 18 * Duration.millisecond, task)
        }

        // 回答快一点
        if (!turn.answer.isEmpty()) {
            streamText(turn.answer, false, 12 * Duration.millisecond, task)
        }

            record(AI, turn.answer)
            sleep(Duration.Zero)
            return
        }

        // ===== 真实联网逻辑（保留注释，未来启用）=====
//        const INDEX = 6
//        var slice = ''
//        let output = StringBuilder()
//        let buffer = Array<Byte>(1024 * 8, repeat:0)
//
//        let response = send(input, stream: true)
//
//        var length = response.body.read(buffer)
//        while (length != 0) {
//            let text = String.fromUtf8(buffer[..length])
//            for (line in text.split('\n', removeEmpty: true)) {
//                if (line.size > INDEX && line[INDEX] == b'{') {
//                    let json = line[INDEX..line.size]
//                    let reason = !json.contains('"reasoning_content":null')
//                    slice = parse(json, reason: reason)
//                    if (!reason && context) {
//                        if (output.size == 0) {
//                            slice = slice.trimStart('\n')
//                        }
//                        output.append(slice)
//                    }
//                    if (!task(slice, reason)) {
//                        record(AI, output.toString())
//                        return
//                    }
//                }
//            }
//            length = response.body.read(buffer)
//        }
//        record(AI, output.toString())
    }

    //复位对话，即清空对话上下文
    public func reset() {
        history.reset()
        mockState = 0  // 复位多轮状态
    }
}
