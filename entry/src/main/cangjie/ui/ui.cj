/**
 * Created on 2025/12/31
 */
package ohos_app_cangjie_entry.ui

import ohos.state_macro_manage.r
import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import ohos.resource_manager.*

import ohos.state_macro_manage.r

import ohos.base.*
import ohos.component.*
import ohos.state_manage.*
import ohos.state_macro_manage.*
import ohos.resource_manager.*

@Component
public class Switch {
    var caption: String = ''
    var onImage: AppResource
    var offImage: AppResource
    var onChange: (Bool) -> Unit = { _ => }

    @State
    var state:Bool = false;

    func build() {
        Text {
            ImageSpan(if (state) {onImage} else {offImage})
            .width(18).height(18).objectFit(ImageFit.Contain)
            .verticalAlign(ImageSpanAlignment.CENTER)
            .margin(right:5)

            Span(caption)
            .fontColor(if (state) {0x3f82ee} else {0x717171})
            .backgroundColor(if (state) {0xe7f0fe} else {0xf5f5f5})
            .layoutWeight(1).borderRadius(50).fontSize(14)
        }
        .backgroundColor(if (state) {0xe7f0fe} else {0xf5f5f5})
        .borderRadius(50).padding(top:7,bottom:7,left:10,right:10)
        .onClick{ _ => state = !state; onChange(state) }
    }
}


@Builder   //产生消息行中的信息发送方图标
public func ChatAvatar(src!: AppResource, size!: Int64 = 50) {
    Image(src).width(size).height(size).borderRadius(size / 2)
}


@Component
public class MessageLine {
    @Prop var content: String  //消息内容, @Prop语义与@State相同，但必须使用父组件提供的变量进行初始化
    @Prop var reason: String   //消息中的思维链内容
    @Prop var self: Bool       //self为true: 用户消息行，false: AI消息行
    @State var showReason: Bool = true  //是否显示思维链内容，点击相应的图标可以收起/展开思维链内容

    func build() {
        if (self) {  //self为真时说明是用户消息
            userMessageLine()     //生成用户消息行
        } else {
            aiMessageLine()       //生成AI消息行
        }
    }

    @Builder
    func userMessageLine() {  //生成用户消息行
        Column(3) {
            Row {
                Row {
                    Text(content).fontColor(0x000000).fontSize(16).lineHeight(26)  //Text显示内容
                }.constraintSize(maxWidth: 90.percent)
                 .padding(top: 7, bottom: 7, right: 16, left: 16)
                 .backgroundColor(0xebf3fe).borderRadius(20)
                Row {
                    ChatAvatar(src: @r(app.media.user), size: 36)                 //ChatAvatar显示发送方图标（在右）
                }.margin(left: 10)
            }.justifyContent(FlexAlign.End).alignItems(VerticalAlign.Top).width(100.percent)
        }.width(100.percent).padding(right: 5, left: 5)
    }

    @Builder
    func aiMessageLine() {  //生成AI消息行
        Column(3) {
            Row {
                Row {
                    ChatAvatar(src: @r(app.media.system), size: 36)              //ChatAvatar显示发送方图标（在左）
                }.margin(top: 5)
                Row {
                    if (content == '' && reason == '') {  //当消息空时，显示一个表示表示正在装载中的动图 app.media.loading是一个GIF动图
                        Row { Image(@r(app.media.loading)).width(25).height(25) }
                        .padding(top: 7, bottom: 7, right: 16, left: 16).backgroundColor(0xffffff)
                    }
                    Column {
                        if (reason != '') {  //如果思维链输出不空
                            Column {
                                Row {
                                    Text('已深度思考')
                                    .fontWeight(Bold).fontColor(0x777777).fontSize(14)
                                    .lineHeight(20).margin(right: 10)
                                    //显示收起/展开图像“按钮”
                                    Image(if (showReason) { @r(app.media.on) } else { @r(app.media.down) }).width(20).height(20)
                                }
                                .padding(top: 7, bottom: 7, right: 16, left: 16)
                                .width(90.percent)
                                .justifyContent(FlexAlign.Start)
                                .onClick {_ => showReason = !showReason}  //"已深度思考"行被点击时，showReason取反 --> 引起重绘 --> 展开/收取思维链输出
                                if (showReason) {  //显示思维链输出
                                    Row {
                                        Row().width(10)  //思维链输出的左侧留空
                                        Row {            //0x777777决定思维链输出的文字是灰色
                                            Text(reason).fontColor(0x777777).fontSize(14).lineHeight(20)
                                        }.padding(top: 7, bottom: 0, right: 16, left: 10)
                                         .borderStyle(BorderStyle.Solid)
                                         .borderWidth(EdgeWidths(left: 2.vp))   //形成思维链输出左侧的灰色边线
                                         .borderColor(0xe5e5e5)
                                    }.width(90.percent)
                                }
                            }
                        }
                        if (content != '') {   //内容不空，显示内容
                            Row {              //0x000000表示0红0绿0蓝，确定内容文本字体为黑色
                                Text(content).fontColor(0x000000).fontSize(16).lineHeight(26)
                            }.width(90.percent).padding(top: 7, bottom: 7, right: 16, left: 16)
                             .backgroundColor(0xffffff)
                        }
                    }
                }
            }.justifyContent(FlexAlign.Start).alignItems(VerticalAlign.Top).width(100.percent)
        }.width(100.percent).padding(right: 5, left: 5)
    }
}
