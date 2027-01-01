import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const XiaopuApp());

class XiaopuApp extends StatelessWidget {
  const XiaopuApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '笑铺日记',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF247A57), useMaterial3: true),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  String store = '全部门店';
  List<String> stores = ['门店一', '门店二'];
  List<Map<String, dynamic>> logs = [];
  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> members = [];
  bool loaded = false;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString('xiaopu_data');
    if (s != null) {
      final d = jsonDecode(s);
      stores = List<String>.from(d['stores'] ?? stores);
      logs = List<Map<String,dynamic>>.from((d['logs'] ?? []).map((x)=>Map<String,dynamic>.from(x)));
      products = List<Map<String,dynamic>>.from((d['products'] ?? []).map((x)=>Map<String,dynamic>.from(x)));
      members = List<Map<String,dynamic>>.from((d['members'] ?? []).map((x)=>Map<String,dynamic>.from(x)));
    }
    if (mounted) setState(() { loaded = true; });
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('xiaopu_data', jsonEncode({'stores':stores,'logs':logs,'products':products,'members':members}));
    if (mounted) setState(() {});
  }

  List<Map<String,dynamic>> get visibleLogs => logs.where((x)=>store=='全部门店'||x['store']==store).toList();
  double sum(String type) => visibleLogs.where((x)=>x['type']==type).fold(0.0,(a,x)=>a+(x['amount'] as num).toDouble());
  String money(num n) => '¥${n.toStringAsFixed(2)}';

  Future<void> addLog() async {
    String type='收入', category='营业收入', memo='', amount='';
    String selected=store=='全部门店'?stores.first:store;
    await showDialog(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(
      title: const Text('新增经营记录'),
      content: SingleChildScrollView(child: Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:selected,decoration:const InputDecoration(labelText:'所属门店'),items:stores.map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>refresh(()=>selected=v!)),
        DropdownButtonFormField<String>(value:type,decoration:const InputDecoration(labelText:'记录类型'),items:['收入','支出'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>refresh(()=>type=v!)),
        TextFormField(initialValue:category,decoration:const InputDecoration(labelText:'分类'),onChanged:(v)=>category=v),
        TextFormField(decoration:const InputDecoration(labelText:'金额（元）'),keyboardType:TextInputType.number,onChanged:(v)=>amount=v),
        TextFormField(decoration:const InputDecoration(labelText:'备注'),onChanged:(v)=>memo=v),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('取消')),FilledButton(onPressed:(){
        final n=double.tryParse(amount);
        if(n==null||n<=0)return;
        logs.insert(0,{'store':selected,'type':type,'category':category,'amount':n,'memo':memo,'date':DateTime.now().toIso8601String()});
        Navigator.pop(ctx);save();
      },child:const Text('保存'))],
    )));
  }

  Future<void> addProduct() async {
    String name='',qty='0',price='0',selected=store=='全部门店'?stores.first:store;
    await showDialog(context:context,builder:(ctx)=>AlertDialog(title:const Text('添加库存商品'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      DropdownButtonFormField<String>(value:selected,decoration:const InputDecoration(labelText:'门店'),items:stores.map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>selected=v!),
      TextField(decoration:const InputDecoration(labelText:'商品名称'),onChanged:(v)=>name=v),
      TextField(decoration:const InputDecoration(labelText:'库存数量'),keyboardType:TextInputType.number,onChanged:(v)=>qty=v),
      TextField(decoration:const InputDecoration(labelText:'售价（元）'),keyboardType:TextInputType.number,onChanged:(v)=>price=v),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('取消')),FilledButton(onPressed:(){
      if(name.trim().isEmpty)return;
      products.add({'name':name,'qty':int.tryParse(qty)??0,'price':double.tryParse(price)??0,'store':selected});
      Navigator.pop(ctx);save();
    },child:const Text('保存'))]));
  }

  Future<void> addMember() async {
    String name='',phone='',selected=store=='全部门店'?stores.first:store;
    await showDialog(context:context,builder:(ctx)=>AlertDialog(title:const Text('新增会员'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      DropdownButtonFormField<String>(value:selected,decoration:const InputDecoration(labelText:'所属门店'),items:stores.map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>selected=v!),
      TextField(decoration:const InputDecoration(labelText:'会员姓名'),onChanged:(v)=>name=v),
      TextField(decoration:const InputDecoration(labelText:'联系电话'),keyboardType:TextInputType.phone,onChanged:(v)=>phone=v),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('取消')),FilledButton(onPressed:(){
      if(name.trim().isEmpty)return;
      members.add({'name':name,'phone':phone,'store':selected,'joined':DateTime.now().toIso8601String()});
      Navigator.pop(ctx);save();
    },child:const Text('保存'))]));
  }

  Future<void> manageStores() async {
    String name='';
    await showDialog(context:context,builder:(ctx)=>AlertDialog(title:const Text('门店管理'),content:Column(mainAxisSize:MainAxisSize.min,children:[
      ...stores.map((s)=>ListTile(title:Text(s),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:(){
        setState(()=>stores.remove(s)); if(store==s)store='全部门店'; save(); Navigator.pop(ctx);
      }))),
      TextField(decoration:const InputDecoration(labelText:'新增门店名称'),onChanged:(v)=>name=v),
    ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('关闭')),FilledButton(onPressed:(){
      if(name.trim().isNotEmpty&&stores.length<5){stores.add(name.trim());save();}
      Navigator.pop(ctx);
    },child:const Text('添加'))]));
  }

  @override
  Widget build(BuildContext context) {
    if(!loaded)return const Scaffold(body:Center(child:CircularProgressIndicator()));
    final pages=[dashboard(),journal(),inventory(),memberPage()];
    return Scaffold(
      appBar:AppBar(title:const Text('笑铺日记',style:TextStyle(fontWeight:FontWeight.bold)),actions:[
        PopupMenuButton<String>(initialValue:store,onSelected:(v)=>setState(()=>store=v),itemBuilder:(c)=>['全部门店',...stores].map((s)=>PopupMenuItem(value:s,child:Text(s))).toList(),child:Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[Text(store),const Icon(Icons.expand_more)]))),
        IconButton(tooltip:'门店管理',onPressed:manageStores,icon:const Icon(Icons.store_mall_directory_outlined))
      ]),
      body:pages[tab],
      floatingActionButton:tab==1?FloatingActionButton.extended(onPressed:addLog,icon:const Icon(Icons.add),label:const Text('记一笔')):tab==2?FloatingActionButton.extended(onPressed:addProduct,icon:const Icon(Icons.add),label:const Text('添加商品')):tab==3?FloatingActionButton.extended(onPressed:addMember,icon:const Icon(Icons.person_add),label:const Text('添加会员')):null,
      bottomNavigationBar:NavigationBar(selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const[
        NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home),label:'首页'),
        NavigationDestination(icon:Icon(Icons.menu_book_outlined),selectedIcon:Icon(Icons.menu_book),label:'日记'),
        NavigationDestination(icon:Icon(Icons.inventory_2_outlined),selectedIcon:Icon(Icons.inventory_2),label:'库存'),
        NavigationDestination(icon:Icon(Icons.people_outline),selectedIcon:Icon(Icons.people),label:'会员'),
      ]),
    );
  }

  Widget dashboard() {
    final income=sum('收入'), expense=sum('支出');
    final today=DateTime.now();
    final todayLogs=visibleLogs.where((x){final d=DateTime.tryParse(x['date']??'');return d!=null&&d.year==today.year&&d.month==today.month&&d.day==today.day;}).toList();
    double todaySum(String t)=>todayLogs.where((x)=>x['type']==t).fold(0.0,(a,x)=>a+(x['amount'] as num).toDouble());
    return ListView(padding:const EdgeInsets.all(16),children:[
      Text('今天经营得怎么样？',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold)),
      const SizedBox(height:4),Text('${today.year}年${today.month}月${today.day}日 · ${store}',style:Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height:16),
      GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,childAspectRatio:1.65,crossAxisSpacing:10,mainAxisSpacing:10,children:[
        metric('今日收入',money(todaySum('收入')),Icons.trending_up),
        metric('今日支出',money(todaySum('支出')),Icons.trending_down),
        metric('今日结余',money(todaySum('收入')-todaySum('支出')),Icons.account_balance_wallet),
        metric('累计记录', '${visibleLogs.length} 笔',Icons.receipt_long),
      ]),
      const SizedBox(height:20),Text('经营概况（当前筛选门店）',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
      const SizedBox(height:8),
      Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[
        line('累计收入',money(income)),line('累计支出',money(expense)),const Divider(),line('累计收支差额',money(income-expense),bold:true),
      ]))),
      const SizedBox(height:16),
      Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text('最近记录',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),TextButton(onPressed:()=>setState(()=>tab=1),child:const Text('全部记录'))]),
      ...visibleLogs.take(5).map(logTile),
      if(visibleLogs.isEmpty) const Padding(padding:EdgeInsets.all(24),child:Text('还没有经营记录，点击“日记”开始记账。',textAlign:TextAlign.center)),
    ]);
  }

  Widget metric(String title,String value,IconData icon)=>Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
    Icon(icon,color:Theme.of(context).colorScheme.primary),Text(title,style:Theme.of(context).textTheme.bodySmall),FittedBox(child:Text(value,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:19))),
  ])));
  Widget line(String a,String b,{bool bold=false})=>Padding(padding:const EdgeInsets.symmetric(vertical:7),child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text(a),Text(b,style:TextStyle(fontWeight:bold?FontWeight.bold:FontWeight.w500,fontSize:bold?18:15))]));
  Widget logTile(Map<String,dynamic> x) {
    final income=x['type']=='收入'; final d=DateTime.tryParse(x['date']??'');
    return Card(child:ListTile(leading:CircleAvatar(child:Icon(income?Icons.add:Icons.remove)),title:Text('${x['category']} · ${x['store']}'),subtitle:Text('${d?.month ?? ''}/${d?.day ?? ''} ${x['memo']??''}'),trailing:Text('${income?'+':'-'}${money(x['amount'] as num)}',style:TextStyle(color:income?Colors.green:Colors.red,fontWeight:FontWeight.bold))));
  }
  Widget journal()=>ListView(padding:const EdgeInsets.all(12),children:[
    Text('经营日记',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold)),
    const SizedBox(height:8),Text('收入与支出记录会自动汇总到经营首页。'),
    const SizedBox(height:8),...visibleLogs.map(logTile),
    if(visibleLogs.isEmpty)const Padding(padding:EdgeInsets.all(30),child:Text('暂无记录，点击右下角“记一笔”。',textAlign:TextAlign.center))
  ]);
  Widget inventory()=>ListView(padding:const EdgeInsets.all(12),children:[
    Text('库存管理',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold)),
    const SizedBox(height:8),...products.where((p)=>store=='全部门店'||p['store']==store).map((p)=>Card(child:ListTile(leading:const Icon(Icons.inventory_2_outlined),title:Text(p['name']),subtitle:Text('${p['store']} · 售价 ${money(p['price'] as num)}'),trailing:Text('库存 ${p['qty']}')))),
    if(products.isEmpty)const Padding(padding:EdgeInsets.all(30),child:Text('暂无商品，点击右下角添加商品。',textAlign:TextAlign.center))
  ]);
  Widget memberPage()=>ListView(padding:const EdgeInsets.all(12),children:[
    Text('会员管理',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold)),
    const SizedBox(height:8),...members.where((m)=>store=='全部门店'||m['store']==store).map((m)=>Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.person)),title:Text(m['name']),subtitle:Text('${m['store']} · ${m['phone']}')))),
    if(members.isEmpty)const Padding(padding:EdgeInsets.all(30),child:Text('暂无会员，点击右下角添加会员。',textAlign:TextAlign.center))
  ]);
}
