package ohos_app_cangjie_entry

internal import ohos.base.LengthProp
internal import ohos.component.Column
internal import ohos.component.Row
internal import ohos.component.Text
internal import ohos.component.CustomView
internal import ohos.component.CJEntry
internal import ohos.component.loadNativeView
internal import ohos.component.FontWeight
internal import ohos.state_manage.SubscriberManager
internal import ohos.state_manage.ObservedProperty
internal import ohos.state_manage.LocalStorage
import ohos.state_macro_manage.Entry
import ohos.state_macro_manage.Component
import ohos.state_macro_manage.State
import ohos.component.Image
import ohos.state_macro_manage.r

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import ohos.resource_manager.*

import ohos_app_cangjie_entry.ui.*
import ohos_app_cangjie_entry.chat.*
import ohos.concurrency.launch

enum ChatState {
    New | Modified   //新对话， 对话进行中
}

enum IOState {
    Empty | Input | Output  //输入空 有输入 AI在输出
    func icon():AppResource {
        match(this) {
            case Empty => @r(app.media.send_disable)
            case Input => @r(app.media.send_enable)
            case Output => @r(app.media.stop)
        }
    }
}

@Entry
@Component
class EntryView {
    @State
    var caption:String = "新对话"

    @State
    var input: String = ""

    @State
    var chatState: ChatState = New

    @State
    var ioState: IOState = Empty

    @State
    var output: String = ""  //AI生成中的答案输出
    @State
    var reasons: String = "" //AI生成中的思维链输出，表明AI得出答案的思考过程和理由

    @State
    var currentChat:GeneralDataSource<Message> =
        GeneralDataSource<Message>()

    // ====== 离线多轮脚本（你就改这里的文案）======
    let demoTurns: Array<MockTurn> = [
        // 第0轮：你好 -> 进入第1轮
        MockTurn(
            matchText: '重庆大学城的今日天气',
            reasoning: '用户现在问的是重庆大学城的今日天气。我需要搜索这个信息来获取准确的结果。\n现在我有了足够的信息来回答用户关于重庆大学城今日天气的问题。重庆大学城位于沙坪坝区，所以我可以综合沙坪坝区的天气数据来给出准确的回答。',
            answer: '重庆大学城（沙坪坝区）今日（2026 年 1 月 12 日，星期一）天气为晴，气温4℃~14℃，无持续风向，微风（<3 级）。\n详细天气信息\n当前实时气温：约8-9℃\n日出时间：07:49，日落时间：18:06\n相对湿度：约75%-92%\n空气质量：轻度污染（部分来源显示为优）\n体感温度：约7-8℃，感觉凉，不舒适\n生活建议\n穿衣：天气偏凉，建议穿上厚外套、羊毛衫或保暖的摇粒绒外套\n运动：较适宜户外运动，但请注意增减衣物\n洗车：适宜洗车\n紫外线：较强，外出建议做好防晒\n需要我把明天（1 月 13 日）的预报也一起发给你吗？',
            state: -1,
            nextState: -1
        ),
        // 第1轮：问“你是谁”
        MockTurn(
            matchText: '可以',
            reasoning: '用户现在需要重庆大学城明天（1 月 13 日）的天气预报，我需要搜索准确信息来回答。\n现在我有了足够的信息来回答用户关于重庆大学城明天天气的问题。多个权威来源（中国气象局、墨迹天气、天气网）都提供了详细数据，我可以整合这些信息给出准确回答。',
            answer: '重庆大学城（沙坪坝区）明日（2026 年 1 月 13 日，星期二）天气为晴转多云，气温6℃~16℃，无持续风向，微风（<3 级）。\n详细天气信息\n日出时间：约07:50，日落时间：约18:07\n湿度：约72%-75%\n空气质量：预计轻度污染\n紫外线：很强，外出需做好防晒\n生活建议\n穿衣：气温回升，建议穿薄外套 + 毛衣，早晚偏凉可加件厚外套\n运动：适宜户外运动，午后阳光较好，适合散步、慢跑等\n洗车：较适宜洗车，未来 1-2 天无明显降水\n健康：空气轻度污染，敏感人群外出建议佩戴口罩\n需要我把周三（1 月 14 日）的预报也一起发给你吗？',
            state: -1,
            nextState: -1
        ),
        // 任意轮：问“1+1=？”
        MockTurn(
            matchText: '乌鲁鲁在哪个国家？',
            reasoning: '用户现在问乌鲁鲁在哪个国家，首先明确核心答案是澳大利亚，还要补充关键信息，比如它的官方名称（艾尔斯岩），位置在澳大利亚北领地的红土中心地区，属于原住民阿南古人的传统领地，还有它的地理和文化意义，比如巨型单体岩石、世界文化和自然双重遗产，这样回答更全面。\n首先结论先行：乌鲁鲁（Uluru，也译作艾尔斯岩）位于澳大利亚。\n然后补充细节：\n具体位置：澳大利亚北部的北领地（Northern Territory），地处澳洲内陆的红土中心地区，距离爱丽丝泉约 450 公里。\n名称：官方正式名称为乌鲁鲁 - 卡塔丘塔国家公园（Uluru-Kata Tjuta National Park），乌鲁鲁是当地原住民阿南古人（Anangu）的传统称呼，艾尔斯岩是欧洲殖民者命名的。\n文化与地理价值：巨型单体砂岩岩石，是澳大利亚的地标之一，被列入世界文化和自然双重遗产，对阿南古人具有神圣的文化意义，如今攀爬乌鲁鲁已被禁止，以尊重原住民文化。\n最后按要求加一个具体的交付物提议，比如要不要整理乌鲁鲁的核心旅游和文化知识点。',
            answer: '乌鲁鲁（Uluru，也译作艾尔斯岩）位于澳大利亚。\n它具体坐落在澳大利亚北部的北领地（Northern Territory），地处澳洲内陆的红土中心地区，距离北领地的重要城镇爱丽丝泉约 450 公里，归属于乌鲁鲁 - 卡塔丘塔国家公园。\n乌鲁鲁是当地原住民阿南古人（Anangu）的传统领地，“乌鲁鲁” 是阿南古人对这块巨型单体砂岩的传统称呼，“艾尔斯岩” 则是欧洲殖民者的命名，如今这里的官方正式名称为乌鲁鲁 - 卡塔丘塔国家公园，该区域也被列入世界文化和自然双重遗产，因对原住民的神圣文化意义，如今攀爬乌鲁鲁已被永久禁止。\n需要我整理一份乌鲁鲁的核心旅游和文化知识点清单吗？',
            state: -1,
            nextState: -1
        ),
        // 兜底
        MockTurn(
            matchText: '默认',
            reasoning: '没有命中脚本，提示如何扩展。',
            answer: '未命中预置问题。请在 demoTurns 里新增 MockTurn(matchText/ reasoning/ answer/ state/ nextState)。',
            state: -1,
            nextState: -1
        )

    ]

    //如密钥失效，至硅基流动自行注册，https://cloud.siliconflow.cn/account/ak
    var robot: LLM = LLM(
        url: 'https://api.siliconflow.cn/v1/chat/completions',
        key: 'sk-clakyopqtjvdyrspetfestakwsgpfkrsyakcxamzoqjicowb',
        model: 'deepseek-ai/DeepSeek-V3',
        context: true,

        // ====== 离线演示打开 ======
        mock: true,
        mockTurns: demoTurns
    )

    var taskThread: Option<Future<Unit>> = None  //AI交互线程

    let scroller:Scroller = Scroller()

    func appendMessage() {                       //将当前AI输出加入当前对话的消息列表
        if (!reasons.isEmpty() || !output.isEmpty()) {
            currentChat.append(Message(AI, output, reasons))
            output = "";   reasons = ""
        }
    }

    func stopChat() {
        if (let Some(future) <- taskThread) {
            future.cancel()      //建议AI通信线程终止
            future.get()         //阻塞等待AI通信线程结束
            taskThread = None
        }
        appendMessage()
    }

    func updateIOState() {
        ioState = if (input.isEmpty()) { Empty } else { Input }
    }

    func resetChat() {
        stopChat()            //停止对话
        currentChat.clear()   //清空当前对话的消息列表
        robot.reset()         //重置对话机器人
        input = ""            //将用户输入置空
        chatState = New;  ioState = Empty   //重置状态:新对话，用户输入空
    }

    //在发送/停止按钮被点击时被调用
    func execute() {
        match (ioState) {
            case Output =>  //AI输出中，执行停止功能
                stopChat(); updateIOState()
                return
            case Empty => return  //用户输入为空，直接返回
            case Input => ()      //用户输入非空，应执行发送功能
        }
        //以下代码执行发送功能
        if (let New <- chatState) { caption = input }
        chatState = Modified; ioState = Output
        currentChat.append(Message(User, input, ''))
        input = ''
        //新建线程发送请求，在流式传输中接收大模型输出
        taskThread = spawn {
            robot.chat(currentChat[-1].content) { //尾随lambda开始
                slice: String, reason: Bool =>
                if (Thread.currentThread.hasPendingCancellation) {
                    return false
                }
                launch { // 在主线程中将文本更新到显示组件上
                    if (reason) { //reason标识当前片段是否为思维链内容
                        reasons += slice
                    } else {
                        output += slice
                    }
                    scroller.scrollEdge(Edge.Bottom)
                }
                return true
            }   //尾随lambda结束
            if (Thread.currentThread.hasPendingCancellation) { return }
            // 流式传输完成 -> 将完整消息添加到当前对话
            launch {
                appendMessage()
                updateIOState()
            }
        }
    }

    @Builder
    func greeting() {
        Column {
            Image(@r(app.media.logo))
                .width(80).height(60).margin(top:20).borderRadius(20)
            Text("嗨! 我是DeepSeek的复刻")
                .fontSize(20).fontWeight(Bold).margin(top:20)
            Text("基于仓颉编程语言+鸿蒙打造~")
                .margin(top:15).fontColor(0x999999)
                .width(300).textAlign(TextAlign.Center)
        }.width(100.percent).height(60.percent)
    }

    @Builder
    func titleBar() {
        Row {
            Image(@r(app.media.history))
                .fillColor(0x000000).size(width:30,height:30)
            Text(caption)
                .fontSize(17).fontWeight(Bold).maxLines(1)
                .textOverflow(TextOverflow.Ellipsis)
                .width(75.percent).textAlign(TextAlign.Center)
            Image(@r(app.media.new))
                .fillColor(0x00ff00).size(width:30,height:30)
                .onClick{
                    _ =>
                        resetChat()
                        caption = "新对话"
                }
       }.width(100.percent).padding(left:5,right:5,bottom:15,top:5)
    }

    @Builder
    func inputBox() {
        Row {
            TextInput(text: input, placeholder: "写给DeepSeek的消息")
                .height(50).fontColor(0x717171).backgroundColor(0xf5f5f5)
                .layoutWeight(1).borderRadius(50).margin(bottom:10)
                .onChange {
                    value =>
                        input = value;
                        match (ioState) {
                            case Output => ()
                            case _ => ioState = if (input.isEmpty()) {Empty} else {Input}
                        }
                }
        }
    }

    @Builder
    func controlBar() {
        Row {
            Row {
                Switch( caption: "深度思考(R1)",
                        onImage: @r(app.media.deepthink_on),
                        offImage: @r(app.media.deepthink_off),
                        onChange: { on:Bool =>
                            robot.changeModel(
                                if (on) {'deepseek-ai/DeepSeek-R1'}
                                else {'deepseek-ai/DeepSeek-V3'})
                        }
                )
                Row().width(5)

                Switch( caption: "联网搜索",
                        onImage: @r(app.media.net_on),
                        offImage: @r(app.media.net_off)
                )
            }.width(70.percent).justifyContent(FlexAlign.Start)

            Row {
                Button().shape(ShapeType.Normal)
                .height(30).width(30).borderRadius(30)
                .backgroundImage(src:ioState.icon())
                .backgroundImageSize(width:30,height:30)
                .backgroundColor(0xffffff)
                .onClick{ execute() }
            }.width(30.percent).justifyContent(FlexAlign.End)
        }
    }

    @Builder
    func messageBox() {
      Scroll(scroller) {
        Column(10) {
          LazyForEach(
            currentChat,itemGeneratorFunc:
            { x: Message, _: Int64 =>
                MessageLine(content: x.content,reason: x.reason,
                    self: if (let User <- x.role) {true} else {false})
            }
          )
          if (let (Modified, Output) <- (chatState,ioState)) {
              MessageLine(content:output, reason:reasons, self:false)
          }
        }.padding(top: 0, bottom: 20)
      }.align(Alignment.TopStart).layoutWeight(1)
       .backgroundColor(0xffffff)
    }

    func build() {
        Column {
            titleBar()
            if (let New <- chatState ){
                greeting()
            }
            messageBox()
            Column(10) {
                inputBox();
                controlBar();
            }.width(100.percent)
            .justifyContent(FlexAlign.SpaceBetween)
            .alignItems(HorizontalAlign.Start)
        }.padding(left:10,right:10,top:5)
    }
}