import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_locale.dart';
import '../core/localized_text.dart';
import '../services/admin_service.dart';
import '../theme/app_colors.dart';
import '../widgets/payment/qr_viewer_screen.dart';

class AdminPaymentDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> payment;
  const AdminPaymentDetailsScreen({super.key, required this.payment});

  @override
  State<AdminPaymentDetailsScreen> createState() => _AdminPaymentDetailsScreenState();
}

class _AdminPaymentDetailsScreenState extends State<AdminPaymentDetailsScreen> {
  late Map<String, dynamic> _payment;
  bool _busy = false;

  @override
  void initState() { super.initState(); _payment = Map<String, dynamic>.from(widget.payment); }

  Map<String, dynamic> get _payload {
    try {
      final raw = _payment['items'];
      if (raw is String) {
        final x = __decode(raw);
        if (x is List && x.isNotEmpty && x.first is Map) return Map<String, dynamic>.from(x.first);
      }
      if (raw is List && raw.isNotEmpty && raw.first is Map) return Map<String, dynamic>.from(raw.first);
    } catch (_) {}
    return {};
  }

  dynamic __decode(String s) { try { return jsonDecode(s); } catch (_) { return null; } }

  String _code() => (_payment['order_code'] ?? _payment['public_id'] ?? '').toString();
  String _status() => (_payment['status'] ?? 'pending').toString();
  double _amount() => _num(_payload['amount'] ?? _payment['total_price']);
  double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  Color _statusColor(String s) {
    switch (s) { case 'confirmed': return AppColors.success; case 'failed': return AppColors.error; case 'cancelled': return AppColors.textHint; default: return AppColors.warning; }
  }
  String _statusLabel(String s) {
    switch (s) { case 'confirmed': return 'مؤكد'; case 'failed': return 'فشل التحقق'; case 'cancelled': return 'ملغى'; default: return 'قيد المراجعة'; }
  }
  String _purpose(String s) {
    const m={'store':'شراء من متجر','delivery':'مقابل توصيل','repair':'مقابل إصلاح','flexy':'فليكسي','installment':'تقسيط','wallet':'إيداع رصيد','other':'أخرى'}; return m[s] ?? s;
  }
  String _method(String s) {
    const m={'baridimob':'بريدي موب','ccp':'CCP','binance':'Binance (USDT)'}; return m[s] ?? s;
  }
  String _fmt(dynamic raw) { try { final d=DateTime.parse('$raw'.replaceFirst(' ','T')); return '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year} • ${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}:${d.second.toString().padLeft(2,'0')}'; } catch (_) { return '$raw'; } }

  Future<void> _setStatus(String status) async {
    final notes = TextEditingController(text: _payload['admin_notes']?.toString() ?? '');
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: LText('تحديث طلب الدفع'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_statusLabel(status), style: TextStyle(color: _statusColor(status), fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        TextField(controller: notes, maxLines: 4, decoration: InputDecoration(labelText: 'ملاحظات / رد الإدارة', border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)))),
      ]),
      actions: [TextButton(onPressed: ()=>Navigator.pop(ctx,false), child: const LText('إلغاء')), FilledButton(onPressed: ()=>Navigator.pop(ctx,true), child: const LText('حفظ وإرسال'))],
    ));
    if (ok != true) return;
    setState(()=>_busy=true);
    final res=await AdminService.updatePaymentStatus(orderId: (_payment['id'] as num?)?.toInt() ?? int.tryParse('${_payment['id']}') ?? 0, status: status, adminNotes: notes.text.trim());
    if (!mounted) return;
    setState(()=>_busy=false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: LText((res['message'] ?? 'تم تحديث الطلب').toString())));
    if (res['success']==true) setState(()=>_payment={..._payment,'status':status});
  }

  Future<void> _openReceipt() async {
    final url=(_payload['receipt_url'] ?? '').toString(); if(url.isEmpty)return;
    if((_payload['receipt_type'] ?? 'image')=='pdf') { final u=Uri.tryParse(url); if(u!=null && await canLaunchUrl(u)) await launchUrl(u,mode:LaunchMode.externalApplication); }
    else if(mounted) Navigator.push(context,MaterialPageRoute(builder:(_)=>QrViewerScreen(imageUrl:url,title:'دليل التحويل')));
  }

  @override
  Widget build(BuildContext context) {
    final p=_payload; final status=_status(); final color=_statusColor(status); final receipt=(p['receipt_url'] ?? '').toString();
    return Directionality(textDirection: AppLocaleController.instance.direction, child: Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(title: const LText('تفاصيل طلب الدفع'), backgroundColor: Theme.of(context).colorScheme.surface, foregroundColor: Theme.of(context).colorScheme.onSurface, surfaceTintColor: Colors.transparent),
      body: ListView(padding: const EdgeInsets.fromLTRB(14,14,14,32), children: [
        _hero(color,status),
        _card('هوية الطلب', [
          _row('معرف الطلب', _code().isEmpty?'—':_code(), mono:true),
          _row('تاريخ الإنشاء', _fmt(_payment['created_at'])),
          if('${_payment['updated_at']??''}'.trim().isNotEmpty) _row('آخر تحديث', _fmt(_payment['updated_at'])),
        ]),
        _card('العميل', [
          _row('الاسم', '${_payment['user_full_name'] ?? _payment['user_name'] ?? '—'}'),
          if('${_payment['user_phone']??''}'.isNotEmpty) _row('الهاتف', '${_payment['user_phone']}'),
          _row('الحالة', _statusLabel(status)),
        ]),
        _card('تفاصيل العملية', [
          _row('الغرض', _purpose('${p['purpose']??''}')),
          _row('المبلغ', '${_amount().toStringAsFixed(0)} DA', strong:true),
          _row('طريقة الدفع', _method('${p['payment_method']??''}')),
          _row('صاحب الحساب', '${p['payment_account_holder']??'—'}'),
          _row('حساب الاستقبال', '${p['payment_account_number']??'—'}', mono:true),
        ]),
        if(p['reference'] is Map && (p['reference'] as Map).isNotEmpty) _card('مرجع العملية', (p['reference'] as Map).entries.map((e)=>_row(_human(e.key.toString()), '${e.value}')).toList()),
        if(receipt.isNotEmpty) _receipt(receipt, '${p['receipt_type']??'image'}'),
        if('${p['notes']??''}'.trim().isNotEmpty) _card('ملاحظات العميل',[_long('${p['notes']}')]),
        if('${p['admin_notes']??''}'.trim().isNotEmpty) _card('رد الإدارة',[_long('${p['admin_notes']}',color:AppColors.info)]),
        _actions(status),
      ],),
    ));
  }

  Widget _hero(Color color,String status)=>Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:color.withValues(alpha:.10),borderRadius:BorderRadius.circular(22),border:Border.all(color:color.withValues(alpha:.30))),child:Row(children:[Container(width:54,height:54,decoration:BoxDecoration(color:color.withValues(alpha:.14),borderRadius:BorderRadius.circular(16)),child:Icon(Icons.payments_rounded,color:color,size:28)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(_statusLabel(status),style:TextStyle(color:color,fontWeight:FontWeight.w900,fontSize:18)),const SizedBox(height:3),Text(_code().isEmpty?'طلب دفع':_code(),maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize:11,fontWeight:FontWeight.w700))])),Text('${_amount().toStringAsFixed(0)} DA',style:TextStyle(color:color,fontWeight:FontWeight.w900,fontSize:18))]));

  Widget _card(String title,List<Widget> children)=>Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surface,borderRadius:BorderRadius.circular(20),border:Border.all(color:Theme.of(context).dividerColor.withValues(alpha:.35))),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[LText(title,style:TextStyle(color:Theme.of(context).colorScheme.onSurface,fontWeight:FontWeight.w900,fontSize:15)),const SizedBox(height:9),...children]));
  Widget _row(String label,String value,{bool mono=false,bool strong=false})=>Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:112,child:LText(label,style:TextStyle(color:Theme.of(context).colorScheme.onSurfaceVariant,fontSize:11,fontWeight:FontWeight.w700))),const SizedBox(width:8),Expanded(child:Text(value,style:TextStyle(color:Theme.of(context).colorScheme.onSurface,fontSize:13,fontWeight:strong?FontWeight.w900:FontWeight.w600,fontFamily:mono?'monospace':null)))]));
  Widget _long(String value,{Color? color})=>Container(width:double.infinity,padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:(color??Theme.of(context).colorScheme.onSurface).withValues(alpha:.06),borderRadius:BorderRadius.circular(14)),child:Text(value,style:TextStyle(color:color??Theme.of(context).colorScheme.onSurface,fontSize:13,height:1.5)));
  Widget _receipt(String url,String type)=>Container(margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:Theme.of(context).colorScheme.surface,borderRadius:BorderRadius.circular(20),border:Border.all(color:Theme.of(context).dividerColor.withValues(alpha:.35))),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[LText('المرفق / إيصال التحويل',style:TextStyle(color:Theme.of(context).colorScheme.onSurface,fontWeight:FontWeight.w900,fontSize:15)),const SizedBox(height:10),if(type=='image')ClipRRect(borderRadius:BorderRadius.circular(15),child:AspectRatio(aspectRatio:1.6,child:CachedNetworkImage(imageUrl:url,fit:BoxFit.cover,errorWidget:(_,__,___)=>const Center(child:Icon(Icons.broken_image_rounded,size:40)))))else Container(height:110,decoration:BoxDecoration(color:AppColors.info.withValues(alpha:.08),borderRadius:BorderRadius.circular(15)),child:const Center(child:Icon(Icons.picture_as_pdf_rounded,size:44,color:AppColors.info))),const SizedBox(height:10),OutlinedButton.icon(onPressed:_openReceipt,icon:const Icon(Icons.open_in_new_rounded),label:const LText('فتح المرفق'))]));
  Widget _actions(String status)=>_card('إجراءات الطلب',[Wrap(spacing:8,runSpacing:8,children:[if(status=='pending')...[_action('confirmed','تأكيد',AppColors.success),_action('failed','رفض',AppColors.error),_action('cancelled','إلغاء',AppColors.textHint)] else if(status=='confirmed') _action('failed','تغيير إلى فشل',AppColors.error)])]);
  Widget _action(String status,String label,Color color)=>OutlinedButton.icon(onPressed:_busy?null:()=>_setStatus(status),icon:Icon(status=='confirmed'?Icons.check_circle_rounded:status=='failed'?Icons.cancel_rounded:Icons.block_rounded,size:18),label:Text(label),style:OutlinedButton.styleFrom(foregroundColor:color,side:BorderSide(color:color.withValues(alpha:.5))));
  String _human(String k)=>k.replaceAll('_',' ');
}

