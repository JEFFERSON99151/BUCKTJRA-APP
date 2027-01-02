import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local-first seller storage. Network publication is intentionally separate.
class SellerRepository {
  SellerRepository._();
  static final instance = SellerRepository._();
  Database? _db;
  Future<Database> get database async {
    if (_db != null) return _db!;
    final root = await getDatabasesPath();
    _db = await openDatabase(p.join(root, 'bucktjra_sellers.db'), version: 1,
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE sellers(id TEXT PRIMARY KEY, name TEXT NOT NULL, business_id TEXT NOT NULL, category TEXT NOT NULL, bio TEXT NOT NULL DEFAULT \'\', logo_url TEXT NOT NULL DEFAULT \'\', banner_url TEXT NOT NULL DEFAULT \'\', verified INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL)');
        await db.execute('CREATE TABLE seller_followers(seller_id TEXT NOT NULL, follower_id TEXT NOT NULL, created_at TEXT NOT NULL, PRIMARY KEY(seller_id,follower_id))');
        await db.execute('CREATE TABLE seller_posts(id TEXT PRIMARY KEY, seller_id TEXT NOT NULL, body TEXT NOT NULL, created_at TEXT NOT NULL)');
        await db.execute('CREATE TABLE seller_offers(id TEXT PRIMARY KEY, seller_id TEXT NOT NULL, product_id TEXT NOT NULL, discount_percent INTEGER NOT NULL, ends_at TEXT NOT NULL, active INTEGER NOT NULL)');
        await db.execute('CREATE TABLE seller_coupons(code TEXT PRIMARY KEY, seller_id TEXT NOT NULL, discount_percent INTEGER NOT NULL, usage_limit INTEGER NOT NULL, used_count INTEGER NOT NULL DEFAULT 0, expires_at TEXT)');
        await db.execute('CREATE TABLE seller_events(id INTEGER PRIMARY KEY AUTOINCREMENT, seller_id TEXT NOT NULL, event_type TEXT NOT NULL, value REAL NOT NULL DEFAULT 1, created_at TEXT NOT NULL)');
      });
    return _db!;
  }
  Future<void> saveSeller(Map<String,Object?> seller) async {
    for (final key in ['id','name','business_id','category']) {
      if ((seller[key] as String? ?? '').trim().isEmpty) throw ArgumentError('Campo obrigatório: $key');
    }
    await (await database).insert('sellers', {...seller,'created_at':DateTime.now().toUtc().toIso8601String()}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  Future<List<Map<String,Object?>>> sellers() async => (await database).query('sellers',orderBy:'name COLLATE NOCASE');
  Future<void> follow(String sellerId,String followerId) async {
    if (sellerId.isEmpty || followerId.isEmpty) throw ArgumentError('Identificadores obrigatórios.');
    await (await database).insert('seller_followers',{'seller_id':sellerId,'follower_id':followerId,'created_at':DateTime.now().toUtc().toIso8601String()},conflictAlgorithm:ConflictAlgorithm.ignore);
  }
  Future<void> unfollow(String sellerId, String followerId) async {
    await (await database).delete('seller_followers', where: 'seller_id=? AND follower_id=?', whereArgs: [sellerId, followerId]);
  }
  Future<List<Map<String,Object?>>> posts(String sellerId) async =>
      (await database).query('seller_posts', where: 'seller_id=?', whereArgs: [sellerId], orderBy: 'created_at DESC');
  Future<int> followerCount(String sellerId) async {
    final rows=await (await database).rawQuery('SELECT COUNT(*) AS total FROM seller_followers WHERE seller_id=?',[sellerId]);
    return Sqflite.firstIntValue(rows) ?? 0;
  }
  Future<void> publishPost(String id,String sellerId,String body) async {
    if (body.trim().isEmpty) throw ArgumentError('Publicação vazia.');
    await (await database).insert('seller_posts',{'id':id,'seller_id':sellerId,'body':body.trim(),'created_at':DateTime.now().toUtc().toIso8601String()},conflictAlgorithm:ConflictAlgorithm.replace);
  }
  Future<int> redeemCoupon(String code) async {
    final db=await database;
    return db.transaction((txn) async {
      final rows=await txn.query('seller_coupons',where:'code=?',whereArgs:[code.trim().toUpperCase()],limit:1);
      if(rows.isEmpty) return 0;
      final row=rows.first; final expiry=row['expires_at'] as String?;
      if((row['used_count'] as int)>=(row['usage_limit'] as int) || (expiry!=null && DateTime.parse(expiry).isBefore(DateTime.now().toUtc()))) return 0;
      await txn.rawUpdate('UPDATE seller_coupons SET used_count=used_count+1 WHERE code=?',[code.trim().toUpperCase()]);
      return row['discount_percent'] as int;
    });
  }
  Future<void> createCoupon({required String code,required String sellerId,required int discountPercent,required int usageLimit}) async {
    final normalized=code.trim().toUpperCase();
    if(!RegExp(r'^[A-Z0-9_-]{3,24}$').hasMatch(normalized)||discountPercent<1||discountPercent>90||usageLimit<1) throw ArgumentError('Cupom inválido.');
    await (await database).insert('seller_coupons',{'code':normalized,'seller_id':sellerId,'discount_percent':discountPercent,'usage_limit':usageLimit,'used_count':0});
  }
  Future<Map<String,num>> analytics(String sellerId) async {
    final rows=await (await database).rawQuery('SELECT event_type, SUM(value) AS value FROM seller_events WHERE seller_id=? GROUP BY event_type',[sellerId]);
    return {for(final row in rows) row['event_type'] as String:(row['value'] as num? ?? 0)};
  }
  Future<void> close() async { await _db?.close(); _db=null; }
}
