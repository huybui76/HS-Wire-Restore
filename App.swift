import SwiftUI
import UniformTypeIdentifiers

struct Row:Identifiable {
    let id=UUID()
    let name:String
    let text:String
    let file:URL?
}
struct Panel:View {
    @AppStorage("searchFolder") var root=library.path
    @State var rows=[Row]()
    @State var busy=false
    @State var over=false
    func run(_ urls:[URL]){
        guard !busy,!urls.isEmpty else{return}
        busy=true
        let dir=URL(fileURLWithPath:root)
        DispatchQueue.global(qos:.userInitiated).async {
            for u in urls {
                let row:Row
                do {
                    let r=try restore(u,search:dir)
                    row=Row(name:u.lastPathComponent,text:r.note,file:r.file)
                }catch {row=Row(name:u.lastPathComponent,text:error.localizedDescription,file:nil)}
                DispatchQueue.main.async {rows.insert(row,at:0)}
            }
            DispatchQueue.main.async {busy=false}
        }
    }
    func choose(_ folder:Bool){
        let p=NSOpenPanel()
        p.canChooseDirectories=folder;p.canChooseFiles = !folder;p.allowsMultipleSelection = !folder
        p.directoryURL=folder ? URL(fileURLWithPath:root) : patches
        if !folder {p.allowedContentTypes=["cwired","cwire","wired","wire"].compactMap {UTType(filenameExtension:$0)}}
        p.prompt=folder ? "Chọn thư mục" : "Khôi phục"
        if p.runModal() == .OK {
            if folder {root=p.urls[0].path} else {run(p.urls)}
        }
    }
    var body:some View {
        VStack(alignment:.leading,spacing:16){
            HStack {
                Image(systemName:"point.3.connected.trianglepath.dotted").font(.largeTitle).foregroundStyle(.mint)
                Text("HS Wire Restore").font(.title.bold())
                Spacer()
                Button("Thư mục kết quả",systemImage:"folder"){
                    do {
                        try fm.createDirectory(at:output,withIntermediateDirectories:true)
                        NSWorkspace.shared.open(output)
                    }catch {NSApp.presentError(error)}
                }
            }
            VStack(spacing:11){
                if busy {ProgressView().controlSize(.small)} else {
                    Image(systemName:"square.and.arrow.down").font(.title).foregroundStyle(.mint)
                }
                Text(busy ? "Đang kiểm tra patch…" : "Thả tệp vào đây").font(.title2.weight(.semibold))
                Text(".cwired    •    .cwire    •    .wired    •    .wire").font(.system(.body,design:.monospaced)).foregroundStyle(.secondary)
                Button("Chọn tệp…"){choose(false)}.keyboardShortcut("o").buttonStyle(.borderedProminent).controlSize(.large).disabled(busy)
            }.frame(maxWidth:.infinity).padding(.vertical,21)
             .background(Color.mint.opacity(over ? 0.18 : 0.045),in:RoundedRectangle(cornerRadius:16))
             .overlay(RoundedRectangle(cornerRadius:16).stroke(Color.mint.opacity(0.7),style:StrokeStyle(lineWidth:1.2,dash:[6,5])))
             .contentShape(Rectangle()).dropDestination(for:URL.self){urls,_ in
                guard !busy,urls.allSatisfy({$0.isFileURL}) else{return false}
                run(urls);return true
             } isTargeted:{over=$0}
            HStack{
                VStack(alignment:.leading,spacing:4){
                    Text("Thư mục tìm nguồn").bold()
                    Text(root).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary).help(root)
                }
                Spacer()
                Button("Đổi thư mục…"){choose(true)}.disabled(busy)
            }
            Divider()
            HStack {
                Text("Kết quả").font(.headline)
                Spacer()
                if !rows.isEmpty {Button("Xóa danh sách"){rows=[]}.buttonStyle(.link).disabled(busy)}
            }
            if rows.isEmpty {
                Text("Gói .wired được giải nén thành .wire kèm tài nguyên. Với .cwired đóng, ứng dụng tìm nguồn gốc cạnh bản biên dịch trùng từng byte. Ứng dụng không giải mã gói đóng.").foregroundStyle(.secondary).lineSpacing(4).fixedSize(horizontal:false,vertical:true)
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(alignment:.leading,spacing:12){
                        ForEach(rows){row in
                            HStack(alignment:.top){
                                Image(systemName:row.file==nil ? "exclamationmark.circle" : "checkmark.circle.fill").foregroundColor(row.file==nil ? .orange : .mint)
                                VStack(alignment:.leading,spacing:4){
                                    Text(row.name).bold()
                                    Text(row.text).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true).textSelection(.enabled)
                                }
                                Spacer()
                                if let file=row.file {
                                    Button("Finder"){NSWorkspace.shared.activateFileViewerSelecting([file])}
                                    Button("Mở Wire"){
                                        let wire=URL(fileURLWithPath:"/Applications/Resolume Wire/Wire.app")
                                        NSWorkspace.shared.open([file],withApplicationAt:wire,configuration:.init()){_,e in
                                            if let e=e {DispatchQueue.main.async {NSApp.presentError(e)}}
                                        }
                                    }
                                }
                            }
                            Divider()
                        }
                    }
                }
            }
            Text("Lưu bản mới trong ~/Documents/HS Wire Restore").font(.caption).foregroundStyle(.secondary)
        }.padding(24).frame(minWidth:610,minHeight:540)
    }
}
@main struct HSRestore:App {
    var body:some Scene {
        Window("HS Wire Restore",id:"main"){Panel()}.defaultSize(width:700,height:600)
    }
}
