// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $BooksTable extends Books with TableInfo<$BooksTable, Book> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BooksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _coverPathMeta = const VerificationMeta(
    'coverPath',
  );
  @override
  late final GeneratedColumn<String> coverPath = GeneratedColumn<String>(
    'cover_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _backCoverPathMeta = const VerificationMeta(
    'backCoverPath',
  );
  @override
  late final GeneratedColumn<String> backCoverPath = GeneratedColumn<String>(
    'back_cover_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _spinePathMeta = const VerificationMeta(
    'spinePath',
  );
  @override
  late final GeneratedColumn<String> spinePath = GeneratedColumn<String>(
    'spine_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shelfMeta = const VerificationMeta('shelf');
  @override
  late final GeneratedColumn<int> shelf = GeneratedColumn<int>(
    'shelf',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shelfOrderMeta = const VerificationMeta(
    'shelfOrder',
  );
  @override
  late final GeneratedColumn<int> shelfOrder = GeneratedColumn<int>(
    'shelf_order',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stackedOnMeta = const VerificationMeta(
    'stackedOn',
  );
  @override
  late final GeneratedColumn<int> stackedOn = GeneratedColumn<int>(
    'stacked_on',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shelfXMeta = const VerificationMeta('shelfX');
  @override
  late final GeneratedColumn<double> shelfX = GeneratedColumn<double>(
    'shelf_x',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _shelfLeanMeta = const VerificationMeta(
    'shelfLean',
  );
  @override
  late final GeneratedColumn<int> shelfLean = GeneratedColumn<int>(
    'shelf_lean',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _canvasAspectMeta = const VerificationMeta(
    'canvasAspect',
  );
  @override
  late final GeneratedColumn<double> canvasAspect = GeneratedColumn<double>(
    'canvas_aspect',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _canvasLineMeta = const VerificationMeta(
    'canvasLine',
  );
  @override
  late final GeneratedColumn<double> canvasLine = GeneratedColumn<double>(
    'canvas_line',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('en'),
  );
  static const VerificationMeta _totalPagesMeta = const VerificationMeta(
    'totalPages',
  );
  @override
  late final GeneratedColumn<int> totalPages = GeneratedColumn<int>(
    'total_pages',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ScanStatus, String> scanStatus =
      GeneratedColumn<String>(
        'scan_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(ScanStatus.none.name),
      ).withConverter<ScanStatus>($BooksTable.$converterscanStatus);
  static const VerificationMeta _lastReadPageIdMeta = const VerificationMeta(
    'lastReadPageId',
  );
  @override
  late final GeneratedColumn<int> lastReadPageId = GeneratedColumn<int>(
    'last_read_page_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastReadOffsetMeta = const VerificationMeta(
    'lastReadOffset',
  );
  @override
  late final GeneratedColumn<int> lastReadOffset = GeneratedColumn<int>(
    'last_read_offset',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _lastReadAtMeta = const VerificationMeta(
    'lastReadAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastReadAt = GeneratedColumn<DateTime>(
    'last_read_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    author,
    coverPath,
    backCoverPath,
    spinePath,
    shelf,
    shelfOrder,
    stackedOn,
    shelfX,
    shelfLean,
    canvasAspect,
    canvasLine,
    language,
    totalPages,
    scanStatus,
    lastReadPageId,
    lastReadOffset,
    createdAt,
    lastReadAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'books';
  @override
  VerificationContext validateIntegrity(
    Insertable<Book> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    }
    if (data.containsKey('cover_path')) {
      context.handle(
        _coverPathMeta,
        coverPath.isAcceptableOrUnknown(data['cover_path']!, _coverPathMeta),
      );
    }
    if (data.containsKey('back_cover_path')) {
      context.handle(
        _backCoverPathMeta,
        backCoverPath.isAcceptableOrUnknown(
          data['back_cover_path']!,
          _backCoverPathMeta,
        ),
      );
    }
    if (data.containsKey('spine_path')) {
      context.handle(
        _spinePathMeta,
        spinePath.isAcceptableOrUnknown(data['spine_path']!, _spinePathMeta),
      );
    }
    if (data.containsKey('shelf')) {
      context.handle(
        _shelfMeta,
        shelf.isAcceptableOrUnknown(data['shelf']!, _shelfMeta),
      );
    }
    if (data.containsKey('shelf_order')) {
      context.handle(
        _shelfOrderMeta,
        shelfOrder.isAcceptableOrUnknown(data['shelf_order']!, _shelfOrderMeta),
      );
    }
    if (data.containsKey('stacked_on')) {
      context.handle(
        _stackedOnMeta,
        stackedOn.isAcceptableOrUnknown(data['stacked_on']!, _stackedOnMeta),
      );
    }
    if (data.containsKey('shelf_x')) {
      context.handle(
        _shelfXMeta,
        shelfX.isAcceptableOrUnknown(data['shelf_x']!, _shelfXMeta),
      );
    }
    if (data.containsKey('shelf_lean')) {
      context.handle(
        _shelfLeanMeta,
        shelfLean.isAcceptableOrUnknown(data['shelf_lean']!, _shelfLeanMeta),
      );
    }
    if (data.containsKey('canvas_aspect')) {
      context.handle(
        _canvasAspectMeta,
        canvasAspect.isAcceptableOrUnknown(
          data['canvas_aspect']!,
          _canvasAspectMeta,
        ),
      );
    }
    if (data.containsKey('canvas_line')) {
      context.handle(
        _canvasLineMeta,
        canvasLine.isAcceptableOrUnknown(data['canvas_line']!, _canvasLineMeta),
      );
    }
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    }
    if (data.containsKey('total_pages')) {
      context.handle(
        _totalPagesMeta,
        totalPages.isAcceptableOrUnknown(data['total_pages']!, _totalPagesMeta),
      );
    }
    if (data.containsKey('last_read_page_id')) {
      context.handle(
        _lastReadPageIdMeta,
        lastReadPageId.isAcceptableOrUnknown(
          data['last_read_page_id']!,
          _lastReadPageIdMeta,
        ),
      );
    }
    if (data.containsKey('last_read_offset')) {
      context.handle(
        _lastReadOffsetMeta,
        lastReadOffset.isAcceptableOrUnknown(
          data['last_read_offset']!,
          _lastReadOffsetMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('last_read_at')) {
      context.handle(
        _lastReadAtMeta,
        lastReadAt.isAcceptableOrUnknown(
          data['last_read_at']!,
          _lastReadAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Book map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Book(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      )!,
      coverPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_path'],
      ),
      backCoverPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}back_cover_path'],
      ),
      spinePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}spine_path'],
      ),
      shelf: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}shelf'],
      ),
      shelfOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}shelf_order'],
      ),
      stackedOn: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stacked_on'],
      ),
      shelfX: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}shelf_x'],
      ),
      shelfLean: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}shelf_lean'],
      ),
      canvasAspect: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}canvas_aspect'],
      ),
      canvasLine: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}canvas_line'],
      ),
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      totalPages: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_pages'],
      ),
      scanStatus: $BooksTable.$converterscanStatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}scan_status'],
        )!,
      ),
      lastReadPageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_read_page_id'],
      ),
      lastReadOffset: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_read_offset'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      lastReadAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_read_at'],
      ),
    );
  }

  @override
  $BooksTable createAlias(String alias) {
    return $BooksTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ScanStatus, String, String> $converterscanStatus =
      const EnumNameConverter<ScanStatus>(ScanStatus.values);
}

class Book extends DataClass implements Insertable<Book> {
  final int id;
  final String title;
  final String author;
  final String? coverPath;
  final String? backCoverPath;

  /// Sırt fotoğrafı (dik, perspektifi düzeltilmiş). 3B raf görünümü için.
  final String? spinePath;

  /// Raf görünümünde kitabın rafı ve raftaki sırası (null: henüz
  /// yerleştirilmedi, sona eklenir).
  final int? shelf;
  final int? shelfOrder;

  /// Rafta yatık yığında altındaki kitap (null: dik duruyor ya da yığının
  /// en altında). Yığın rafta en alttaki kitabın yerindedir.
  final int? stackedOn;

  /// Raftaki yatay yeri (rafın iç sol kenarından, mantıksal piksel; yığında
  /// en alttaki kitapta). null: soldakinin yanına dizilir.
  final double? shelfX;

  /// Raftaki yatma yönü (-1 sol, 0 dik, 1 sağ; null: henüz bilinmiyor).
  /// Dayanağı alınan kitap bu yana devrilmeyi sürdürür.
  final int? shelfLean;

  /// Düzenlenen sayfaların ortak tuvali: boy / en ve satır yüksekliğinin
  /// ene oranı (bkz. page_tidy.dart `BookCanvas`). null: henüz dolu sayfa yok.
  final double? canvasAspect;
  final double? canvasLine;

  /// Kitap dili, ISO 639-1 (en, tr, ...).
  final String language;
  final int? totalPages;
  final ScanStatus scanStatus;
  final int? lastReadPageId;
  final int? lastReadOffset;
  final DateTime createdAt;
  final DateTime? lastReadAt;
  const Book({
    required this.id,
    required this.title,
    required this.author,
    this.coverPath,
    this.backCoverPath,
    this.spinePath,
    this.shelf,
    this.shelfOrder,
    this.stackedOn,
    this.shelfX,
    this.shelfLean,
    this.canvasAspect,
    this.canvasLine,
    required this.language,
    this.totalPages,
    required this.scanStatus,
    this.lastReadPageId,
    this.lastReadOffset,
    required this.createdAt,
    this.lastReadAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['author'] = Variable<String>(author);
    if (!nullToAbsent || coverPath != null) {
      map['cover_path'] = Variable<String>(coverPath);
    }
    if (!nullToAbsent || backCoverPath != null) {
      map['back_cover_path'] = Variable<String>(backCoverPath);
    }
    if (!nullToAbsent || spinePath != null) {
      map['spine_path'] = Variable<String>(spinePath);
    }
    if (!nullToAbsent || shelf != null) {
      map['shelf'] = Variable<int>(shelf);
    }
    if (!nullToAbsent || shelfOrder != null) {
      map['shelf_order'] = Variable<int>(shelfOrder);
    }
    if (!nullToAbsent || stackedOn != null) {
      map['stacked_on'] = Variable<int>(stackedOn);
    }
    if (!nullToAbsent || shelfX != null) {
      map['shelf_x'] = Variable<double>(shelfX);
    }
    if (!nullToAbsent || shelfLean != null) {
      map['shelf_lean'] = Variable<int>(shelfLean);
    }
    if (!nullToAbsent || canvasAspect != null) {
      map['canvas_aspect'] = Variable<double>(canvasAspect);
    }
    if (!nullToAbsent || canvasLine != null) {
      map['canvas_line'] = Variable<double>(canvasLine);
    }
    map['language'] = Variable<String>(language);
    if (!nullToAbsent || totalPages != null) {
      map['total_pages'] = Variable<int>(totalPages);
    }
    {
      map['scan_status'] = Variable<String>(
        $BooksTable.$converterscanStatus.toSql(scanStatus),
      );
    }
    if (!nullToAbsent || lastReadPageId != null) {
      map['last_read_page_id'] = Variable<int>(lastReadPageId);
    }
    if (!nullToAbsent || lastReadOffset != null) {
      map['last_read_offset'] = Variable<int>(lastReadOffset);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || lastReadAt != null) {
      map['last_read_at'] = Variable<DateTime>(lastReadAt);
    }
    return map;
  }

  BooksCompanion toCompanion(bool nullToAbsent) {
    return BooksCompanion(
      id: Value(id),
      title: Value(title),
      author: Value(author),
      coverPath: coverPath == null && nullToAbsent
          ? const Value.absent()
          : Value(coverPath),
      backCoverPath: backCoverPath == null && nullToAbsent
          ? const Value.absent()
          : Value(backCoverPath),
      spinePath: spinePath == null && nullToAbsent
          ? const Value.absent()
          : Value(spinePath),
      shelf: shelf == null && nullToAbsent
          ? const Value.absent()
          : Value(shelf),
      shelfOrder: shelfOrder == null && nullToAbsent
          ? const Value.absent()
          : Value(shelfOrder),
      stackedOn: stackedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(stackedOn),
      shelfX: shelfX == null && nullToAbsent
          ? const Value.absent()
          : Value(shelfX),
      shelfLean: shelfLean == null && nullToAbsent
          ? const Value.absent()
          : Value(shelfLean),
      canvasAspect: canvasAspect == null && nullToAbsent
          ? const Value.absent()
          : Value(canvasAspect),
      canvasLine: canvasLine == null && nullToAbsent
          ? const Value.absent()
          : Value(canvasLine),
      language: Value(language),
      totalPages: totalPages == null && nullToAbsent
          ? const Value.absent()
          : Value(totalPages),
      scanStatus: Value(scanStatus),
      lastReadPageId: lastReadPageId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReadPageId),
      lastReadOffset: lastReadOffset == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReadOffset),
      createdAt: Value(createdAt),
      lastReadAt: lastReadAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReadAt),
    );
  }

  factory Book.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Book(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      author: serializer.fromJson<String>(json['author']),
      coverPath: serializer.fromJson<String?>(json['coverPath']),
      backCoverPath: serializer.fromJson<String?>(json['backCoverPath']),
      spinePath: serializer.fromJson<String?>(json['spinePath']),
      shelf: serializer.fromJson<int?>(json['shelf']),
      shelfOrder: serializer.fromJson<int?>(json['shelfOrder']),
      stackedOn: serializer.fromJson<int?>(json['stackedOn']),
      shelfX: serializer.fromJson<double?>(json['shelfX']),
      shelfLean: serializer.fromJson<int?>(json['shelfLean']),
      canvasAspect: serializer.fromJson<double?>(json['canvasAspect']),
      canvasLine: serializer.fromJson<double?>(json['canvasLine']),
      language: serializer.fromJson<String>(json['language']),
      totalPages: serializer.fromJson<int?>(json['totalPages']),
      scanStatus: $BooksTable.$converterscanStatus.fromJson(
        serializer.fromJson<String>(json['scanStatus']),
      ),
      lastReadPageId: serializer.fromJson<int?>(json['lastReadPageId']),
      lastReadOffset: serializer.fromJson<int?>(json['lastReadOffset']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      lastReadAt: serializer.fromJson<DateTime?>(json['lastReadAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'author': serializer.toJson<String>(author),
      'coverPath': serializer.toJson<String?>(coverPath),
      'backCoverPath': serializer.toJson<String?>(backCoverPath),
      'spinePath': serializer.toJson<String?>(spinePath),
      'shelf': serializer.toJson<int?>(shelf),
      'shelfOrder': serializer.toJson<int?>(shelfOrder),
      'stackedOn': serializer.toJson<int?>(stackedOn),
      'shelfX': serializer.toJson<double?>(shelfX),
      'shelfLean': serializer.toJson<int?>(shelfLean),
      'canvasAspect': serializer.toJson<double?>(canvasAspect),
      'canvasLine': serializer.toJson<double?>(canvasLine),
      'language': serializer.toJson<String>(language),
      'totalPages': serializer.toJson<int?>(totalPages),
      'scanStatus': serializer.toJson<String>(
        $BooksTable.$converterscanStatus.toJson(scanStatus),
      ),
      'lastReadPageId': serializer.toJson<int?>(lastReadPageId),
      'lastReadOffset': serializer.toJson<int?>(lastReadOffset),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'lastReadAt': serializer.toJson<DateTime?>(lastReadAt),
    };
  }

  Book copyWith({
    int? id,
    String? title,
    String? author,
    Value<String?> coverPath = const Value.absent(),
    Value<String?> backCoverPath = const Value.absent(),
    Value<String?> spinePath = const Value.absent(),
    Value<int?> shelf = const Value.absent(),
    Value<int?> shelfOrder = const Value.absent(),
    Value<int?> stackedOn = const Value.absent(),
    Value<double?> shelfX = const Value.absent(),
    Value<int?> shelfLean = const Value.absent(),
    Value<double?> canvasAspect = const Value.absent(),
    Value<double?> canvasLine = const Value.absent(),
    String? language,
    Value<int?> totalPages = const Value.absent(),
    ScanStatus? scanStatus,
    Value<int?> lastReadPageId = const Value.absent(),
    Value<int?> lastReadOffset = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> lastReadAt = const Value.absent(),
  }) => Book(
    id: id ?? this.id,
    title: title ?? this.title,
    author: author ?? this.author,
    coverPath: coverPath.present ? coverPath.value : this.coverPath,
    backCoverPath: backCoverPath.present
        ? backCoverPath.value
        : this.backCoverPath,
    spinePath: spinePath.present ? spinePath.value : this.spinePath,
    shelf: shelf.present ? shelf.value : this.shelf,
    shelfOrder: shelfOrder.present ? shelfOrder.value : this.shelfOrder,
    stackedOn: stackedOn.present ? stackedOn.value : this.stackedOn,
    shelfX: shelfX.present ? shelfX.value : this.shelfX,
    shelfLean: shelfLean.present ? shelfLean.value : this.shelfLean,
    canvasAspect: canvasAspect.present ? canvasAspect.value : this.canvasAspect,
    canvasLine: canvasLine.present ? canvasLine.value : this.canvasLine,
    language: language ?? this.language,
    totalPages: totalPages.present ? totalPages.value : this.totalPages,
    scanStatus: scanStatus ?? this.scanStatus,
    lastReadPageId: lastReadPageId.present
        ? lastReadPageId.value
        : this.lastReadPageId,
    lastReadOffset: lastReadOffset.present
        ? lastReadOffset.value
        : this.lastReadOffset,
    createdAt: createdAt ?? this.createdAt,
    lastReadAt: lastReadAt.present ? lastReadAt.value : this.lastReadAt,
  );
  Book copyWithCompanion(BooksCompanion data) {
    return Book(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      author: data.author.present ? data.author.value : this.author,
      coverPath: data.coverPath.present ? data.coverPath.value : this.coverPath,
      backCoverPath: data.backCoverPath.present
          ? data.backCoverPath.value
          : this.backCoverPath,
      spinePath: data.spinePath.present ? data.spinePath.value : this.spinePath,
      shelf: data.shelf.present ? data.shelf.value : this.shelf,
      shelfOrder: data.shelfOrder.present
          ? data.shelfOrder.value
          : this.shelfOrder,
      stackedOn: data.stackedOn.present ? data.stackedOn.value : this.stackedOn,
      shelfX: data.shelfX.present ? data.shelfX.value : this.shelfX,
      shelfLean: data.shelfLean.present ? data.shelfLean.value : this.shelfLean,
      canvasAspect: data.canvasAspect.present
          ? data.canvasAspect.value
          : this.canvasAspect,
      canvasLine: data.canvasLine.present
          ? data.canvasLine.value
          : this.canvasLine,
      language: data.language.present ? data.language.value : this.language,
      totalPages: data.totalPages.present
          ? data.totalPages.value
          : this.totalPages,
      scanStatus: data.scanStatus.present
          ? data.scanStatus.value
          : this.scanStatus,
      lastReadPageId: data.lastReadPageId.present
          ? data.lastReadPageId.value
          : this.lastReadPageId,
      lastReadOffset: data.lastReadOffset.present
          ? data.lastReadOffset.value
          : this.lastReadOffset,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastReadAt: data.lastReadAt.present
          ? data.lastReadAt.value
          : this.lastReadAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Book(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('coverPath: $coverPath, ')
          ..write('backCoverPath: $backCoverPath, ')
          ..write('spinePath: $spinePath, ')
          ..write('shelf: $shelf, ')
          ..write('shelfOrder: $shelfOrder, ')
          ..write('stackedOn: $stackedOn, ')
          ..write('shelfX: $shelfX, ')
          ..write('shelfLean: $shelfLean, ')
          ..write('canvasAspect: $canvasAspect, ')
          ..write('canvasLine: $canvasLine, ')
          ..write('language: $language, ')
          ..write('totalPages: $totalPages, ')
          ..write('scanStatus: $scanStatus, ')
          ..write('lastReadPageId: $lastReadPageId, ')
          ..write('lastReadOffset: $lastReadOffset, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastReadAt: $lastReadAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    author,
    coverPath,
    backCoverPath,
    spinePath,
    shelf,
    shelfOrder,
    stackedOn,
    shelfX,
    shelfLean,
    canvasAspect,
    canvasLine,
    language,
    totalPages,
    scanStatus,
    lastReadPageId,
    lastReadOffset,
    createdAt,
    lastReadAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Book &&
          other.id == this.id &&
          other.title == this.title &&
          other.author == this.author &&
          other.coverPath == this.coverPath &&
          other.backCoverPath == this.backCoverPath &&
          other.spinePath == this.spinePath &&
          other.shelf == this.shelf &&
          other.shelfOrder == this.shelfOrder &&
          other.stackedOn == this.stackedOn &&
          other.shelfX == this.shelfX &&
          other.shelfLean == this.shelfLean &&
          other.canvasAspect == this.canvasAspect &&
          other.canvasLine == this.canvasLine &&
          other.language == this.language &&
          other.totalPages == this.totalPages &&
          other.scanStatus == this.scanStatus &&
          other.lastReadPageId == this.lastReadPageId &&
          other.lastReadOffset == this.lastReadOffset &&
          other.createdAt == this.createdAt &&
          other.lastReadAt == this.lastReadAt);
}

class BooksCompanion extends UpdateCompanion<Book> {
  final Value<int> id;
  final Value<String> title;
  final Value<String> author;
  final Value<String?> coverPath;
  final Value<String?> backCoverPath;
  final Value<String?> spinePath;
  final Value<int?> shelf;
  final Value<int?> shelfOrder;
  final Value<int?> stackedOn;
  final Value<double?> shelfX;
  final Value<int?> shelfLean;
  final Value<double?> canvasAspect;
  final Value<double?> canvasLine;
  final Value<String> language;
  final Value<int?> totalPages;
  final Value<ScanStatus> scanStatus;
  final Value<int?> lastReadPageId;
  final Value<int?> lastReadOffset;
  final Value<DateTime> createdAt;
  final Value<DateTime?> lastReadAt;
  const BooksCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.author = const Value.absent(),
    this.coverPath = const Value.absent(),
    this.backCoverPath = const Value.absent(),
    this.spinePath = const Value.absent(),
    this.shelf = const Value.absent(),
    this.shelfOrder = const Value.absent(),
    this.stackedOn = const Value.absent(),
    this.shelfX = const Value.absent(),
    this.shelfLean = const Value.absent(),
    this.canvasAspect = const Value.absent(),
    this.canvasLine = const Value.absent(),
    this.language = const Value.absent(),
    this.totalPages = const Value.absent(),
    this.scanStatus = const Value.absent(),
    this.lastReadPageId = const Value.absent(),
    this.lastReadOffset = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastReadAt = const Value.absent(),
  });
  BooksCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    this.author = const Value.absent(),
    this.coverPath = const Value.absent(),
    this.backCoverPath = const Value.absent(),
    this.spinePath = const Value.absent(),
    this.shelf = const Value.absent(),
    this.shelfOrder = const Value.absent(),
    this.stackedOn = const Value.absent(),
    this.shelfX = const Value.absent(),
    this.shelfLean = const Value.absent(),
    this.canvasAspect = const Value.absent(),
    this.canvasLine = const Value.absent(),
    this.language = const Value.absent(),
    this.totalPages = const Value.absent(),
    this.scanStatus = const Value.absent(),
    this.lastReadPageId = const Value.absent(),
    this.lastReadOffset = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastReadAt = const Value.absent(),
  }) : title = Value(title);
  static Insertable<Book> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<String>? author,
    Expression<String>? coverPath,
    Expression<String>? backCoverPath,
    Expression<String>? spinePath,
    Expression<int>? shelf,
    Expression<int>? shelfOrder,
    Expression<int>? stackedOn,
    Expression<double>? shelfX,
    Expression<int>? shelfLean,
    Expression<double>? canvasAspect,
    Expression<double>? canvasLine,
    Expression<String>? language,
    Expression<int>? totalPages,
    Expression<String>? scanStatus,
    Expression<int>? lastReadPageId,
    Expression<int>? lastReadOffset,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastReadAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (author != null) 'author': author,
      if (coverPath != null) 'cover_path': coverPath,
      if (backCoverPath != null) 'back_cover_path': backCoverPath,
      if (spinePath != null) 'spine_path': spinePath,
      if (shelf != null) 'shelf': shelf,
      if (shelfOrder != null) 'shelf_order': shelfOrder,
      if (stackedOn != null) 'stacked_on': stackedOn,
      if (shelfX != null) 'shelf_x': shelfX,
      if (shelfLean != null) 'shelf_lean': shelfLean,
      if (canvasAspect != null) 'canvas_aspect': canvasAspect,
      if (canvasLine != null) 'canvas_line': canvasLine,
      if (language != null) 'language': language,
      if (totalPages != null) 'total_pages': totalPages,
      if (scanStatus != null) 'scan_status': scanStatus,
      if (lastReadPageId != null) 'last_read_page_id': lastReadPageId,
      if (lastReadOffset != null) 'last_read_offset': lastReadOffset,
      if (createdAt != null) 'created_at': createdAt,
      if (lastReadAt != null) 'last_read_at': lastReadAt,
    });
  }

  BooksCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<String>? author,
    Value<String?>? coverPath,
    Value<String?>? backCoverPath,
    Value<String?>? spinePath,
    Value<int?>? shelf,
    Value<int?>? shelfOrder,
    Value<int?>? stackedOn,
    Value<double?>? shelfX,
    Value<int?>? shelfLean,
    Value<double?>? canvasAspect,
    Value<double?>? canvasLine,
    Value<String>? language,
    Value<int?>? totalPages,
    Value<ScanStatus>? scanStatus,
    Value<int?>? lastReadPageId,
    Value<int?>? lastReadOffset,
    Value<DateTime>? createdAt,
    Value<DateTime?>? lastReadAt,
  }) {
    return BooksCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      coverPath: coverPath ?? this.coverPath,
      backCoverPath: backCoverPath ?? this.backCoverPath,
      spinePath: spinePath ?? this.spinePath,
      shelf: shelf ?? this.shelf,
      shelfOrder: shelfOrder ?? this.shelfOrder,
      stackedOn: stackedOn ?? this.stackedOn,
      shelfX: shelfX ?? this.shelfX,
      shelfLean: shelfLean ?? this.shelfLean,
      canvasAspect: canvasAspect ?? this.canvasAspect,
      canvasLine: canvasLine ?? this.canvasLine,
      language: language ?? this.language,
      totalPages: totalPages ?? this.totalPages,
      scanStatus: scanStatus ?? this.scanStatus,
      lastReadPageId: lastReadPageId ?? this.lastReadPageId,
      lastReadOffset: lastReadOffset ?? this.lastReadOffset,
      createdAt: createdAt ?? this.createdAt,
      lastReadAt: lastReadAt ?? this.lastReadAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (coverPath.present) {
      map['cover_path'] = Variable<String>(coverPath.value);
    }
    if (backCoverPath.present) {
      map['back_cover_path'] = Variable<String>(backCoverPath.value);
    }
    if (spinePath.present) {
      map['spine_path'] = Variable<String>(spinePath.value);
    }
    if (shelf.present) {
      map['shelf'] = Variable<int>(shelf.value);
    }
    if (shelfOrder.present) {
      map['shelf_order'] = Variable<int>(shelfOrder.value);
    }
    if (stackedOn.present) {
      map['stacked_on'] = Variable<int>(stackedOn.value);
    }
    if (shelfX.present) {
      map['shelf_x'] = Variable<double>(shelfX.value);
    }
    if (shelfLean.present) {
      map['shelf_lean'] = Variable<int>(shelfLean.value);
    }
    if (canvasAspect.present) {
      map['canvas_aspect'] = Variable<double>(canvasAspect.value);
    }
    if (canvasLine.present) {
      map['canvas_line'] = Variable<double>(canvasLine.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (totalPages.present) {
      map['total_pages'] = Variable<int>(totalPages.value);
    }
    if (scanStatus.present) {
      map['scan_status'] = Variable<String>(
        $BooksTable.$converterscanStatus.toSql(scanStatus.value),
      );
    }
    if (lastReadPageId.present) {
      map['last_read_page_id'] = Variable<int>(lastReadPageId.value);
    }
    if (lastReadOffset.present) {
      map['last_read_offset'] = Variable<int>(lastReadOffset.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastReadAt.present) {
      map['last_read_at'] = Variable<DateTime>(lastReadAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BooksCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('coverPath: $coverPath, ')
          ..write('backCoverPath: $backCoverPath, ')
          ..write('spinePath: $spinePath, ')
          ..write('shelf: $shelf, ')
          ..write('shelfOrder: $shelfOrder, ')
          ..write('stackedOn: $stackedOn, ')
          ..write('shelfX: $shelfX, ')
          ..write('shelfLean: $shelfLean, ')
          ..write('canvasAspect: $canvasAspect, ')
          ..write('canvasLine: $canvasLine, ')
          ..write('language: $language, ')
          ..write('totalPages: $totalPages, ')
          ..write('scanStatus: $scanStatus, ')
          ..write('lastReadPageId: $lastReadPageId, ')
          ..write('lastReadOffset: $lastReadOffset, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastReadAt: $lastReadAt')
          ..write(')'))
        .toString();
  }
}

class $PagesTable extends Pages with TableInfo<$PagesTable, BookPage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<int> bookId = GeneratedColumn<int>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES books (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sortIndexMeta = const VerificationMeta(
    'sortIndex',
  );
  @override
  late final GeneratedColumn<int> sortIndex = GeneratedColumn<int>(
    'sort_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _printedPageNoMeta = const VerificationMeta(
    'printedPageNo',
  );
  @override
  late final GeneratedColumn<int> printedPageNo = GeneratedColumn<int>(
    'printed_page_no',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isTocMeta = const VerificationMeta('isToc');
  @override
  late final GeneratedColumn<bool> isToc = GeneratedColumn<bool>(
    'is_toc',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_toc" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _pageNoManualMeta = const VerificationMeta(
    'pageNoManual',
  );
  @override
  late final GeneratedColumn<bool> pageNoManual = GeneratedColumn<bool>(
    'page_no_manual',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("page_no_manual" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _imagePathMeta = const VerificationMeta(
    'imagePath',
  );
  @override
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
    'image_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ocrTextMeta = const VerificationMeta(
    'ocrText',
  );
  @override
  late final GeneratedColumn<String> ocrText = GeneratedColumn<String>(
    'ocr_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  late final GeneratedColumnWithTypeConverter<TidyState?, String> tidy =
      GeneratedColumn<String>(
        'tidy',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<TidyState?>($PagesTable.$convertertidyn);
  static const VerificationMeta _untidiedLinesMeta = const VerificationMeta(
    'untidiedLines',
  );
  @override
  late final GeneratedColumn<String> untidiedLines = GeneratedColumn<String>(
    'untidied_lines',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ocrLinesMeta = const VerificationMeta(
    'ocrLines',
  );
  @override
  late final GeneratedColumn<String> ocrLines = GeneratedColumn<String>(
    'ocr_lines',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _editedTextMeta = const VerificationMeta(
    'editedText',
  );
  @override
  late final GeneratedColumn<String> editedText = GeneratedColumn<String>(
    'edited_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<OcrStatus, String> ocrStatus =
      GeneratedColumn<String>(
        'ocr_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(OcrStatus.pending.name),
      ).withConverter<OcrStatus>($PagesTable.$converterocrStatus);
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    sortIndex,
    printedPageNo,
    isToc,
    pageNoManual,
    imagePath,
    ocrText,
    tidy,
    untidiedLines,
    ocrLines,
    editedText,
    ocrStatus,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookPage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('sort_index')) {
      context.handle(
        _sortIndexMeta,
        sortIndex.isAcceptableOrUnknown(data['sort_index']!, _sortIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_sortIndexMeta);
    }
    if (data.containsKey('printed_page_no')) {
      context.handle(
        _printedPageNoMeta,
        printedPageNo.isAcceptableOrUnknown(
          data['printed_page_no']!,
          _printedPageNoMeta,
        ),
      );
    }
    if (data.containsKey('is_toc')) {
      context.handle(
        _isTocMeta,
        isToc.isAcceptableOrUnknown(data['is_toc']!, _isTocMeta),
      );
    }
    if (data.containsKey('page_no_manual')) {
      context.handle(
        _pageNoManualMeta,
        pageNoManual.isAcceptableOrUnknown(
          data['page_no_manual']!,
          _pageNoManualMeta,
        ),
      );
    }
    if (data.containsKey('image_path')) {
      context.handle(
        _imagePathMeta,
        imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta),
      );
    }
    if (data.containsKey('ocr_text')) {
      context.handle(
        _ocrTextMeta,
        ocrText.isAcceptableOrUnknown(data['ocr_text']!, _ocrTextMeta),
      );
    }
    if (data.containsKey('untidied_lines')) {
      context.handle(
        _untidiedLinesMeta,
        untidiedLines.isAcceptableOrUnknown(
          data['untidied_lines']!,
          _untidiedLinesMeta,
        ),
      );
    }
    if (data.containsKey('ocr_lines')) {
      context.handle(
        _ocrLinesMeta,
        ocrLines.isAcceptableOrUnknown(data['ocr_lines']!, _ocrLinesMeta),
      );
    }
    if (data.containsKey('edited_text')) {
      context.handle(
        _editedTextMeta,
        editedText.isAcceptableOrUnknown(data['edited_text']!, _editedTextMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BookPage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookPage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_id'],
      )!,
      sortIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_index'],
      )!,
      printedPageNo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}printed_page_no'],
      ),
      isToc: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_toc'],
      )!,
      pageNoManual: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}page_no_manual'],
      )!,
      imagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_path'],
      ),
      ocrText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ocr_text'],
      )!,
      tidy: $PagesTable.$convertertidyn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}tidy'],
        ),
      ),
      untidiedLines: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}untidied_lines'],
      ),
      ocrLines: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ocr_lines'],
      ),
      editedText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}edited_text'],
      ),
      ocrStatus: $PagesTable.$converterocrStatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}ocr_status'],
        )!,
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PagesTable createAlias(String alias) {
    return $PagesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TidyState, String, String> $convertertidy =
      const EnumNameConverter<TidyState>(TidyState.values);
  static JsonTypeConverter2<TidyState?, String?, String?> $convertertidyn =
      JsonTypeConverter2.asNullable($convertertidy);
  static JsonTypeConverter2<OcrStatus, String, String> $converterocrStatus =
      const EnumNameConverter<OcrStatus>(OcrStatus.values);
}

class BookPage extends DataClass implements Insertable<BookPage> {
  final int id;
  final int bookId;
  final int sortIndex;

  /// Kitaptaki basılı sayfa numarası (OCR'dan; bulunamazsa boş).
  final int? printedPageNo;

  /// Sayfa numarasını kullanıcı elle girdiyse true; yeniden okuma onu ezmez
  /// ve sonraki numarasız sayfalar ondan devam eder.
  /// İçindekiler sayfası olarak işaretlendi mi.
  final bool isToc;
  final bool pageNoManual;

  /// Belgeler klasörüne göre düzleştirilmiş sayfa görüntüsü.
  final String? imagePath;
  final String ocrText;

  /// Fotoğraf düzenlendi mi; düzenleme öncesinden kalan sayfada null.
  final TidyState? tidy;

  /// Düzenlenmiş sayfanın, çekildiği fotoğraftaki satırları ([ocrLines]
  /// biçiminde); düzenleme geri alınınca yerine konur.
  final String? untidiedLines;

  /// Ham OCR satırları ve konumları (JSON). Paragraf ve bölüm başlığı
  /// tespitini yeniden yapabilmek için saklanır.
  final String? ocrLines;

  /// Kullanıcının düzelttiği metin; boşsa [ocrText] kullanılır.
  final String? editedText;
  final OcrStatus ocrStatus;
  final DateTime createdAt;
  const BookPage({
    required this.id,
    required this.bookId,
    required this.sortIndex,
    this.printedPageNo,
    required this.isToc,
    required this.pageNoManual,
    this.imagePath,
    required this.ocrText,
    this.tidy,
    this.untidiedLines,
    this.ocrLines,
    this.editedText,
    required this.ocrStatus,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_id'] = Variable<int>(bookId);
    map['sort_index'] = Variable<int>(sortIndex);
    if (!nullToAbsent || printedPageNo != null) {
      map['printed_page_no'] = Variable<int>(printedPageNo);
    }
    map['is_toc'] = Variable<bool>(isToc);
    map['page_no_manual'] = Variable<bool>(pageNoManual);
    if (!nullToAbsent || imagePath != null) {
      map['image_path'] = Variable<String>(imagePath);
    }
    map['ocr_text'] = Variable<String>(ocrText);
    if (!nullToAbsent || tidy != null) {
      map['tidy'] = Variable<String>($PagesTable.$convertertidyn.toSql(tidy));
    }
    if (!nullToAbsent || untidiedLines != null) {
      map['untidied_lines'] = Variable<String>(untidiedLines);
    }
    if (!nullToAbsent || ocrLines != null) {
      map['ocr_lines'] = Variable<String>(ocrLines);
    }
    if (!nullToAbsent || editedText != null) {
      map['edited_text'] = Variable<String>(editedText);
    }
    {
      map['ocr_status'] = Variable<String>(
        $PagesTable.$converterocrStatus.toSql(ocrStatus),
      );
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PagesCompanion toCompanion(bool nullToAbsent) {
    return PagesCompanion(
      id: Value(id),
      bookId: Value(bookId),
      sortIndex: Value(sortIndex),
      printedPageNo: printedPageNo == null && nullToAbsent
          ? const Value.absent()
          : Value(printedPageNo),
      isToc: Value(isToc),
      pageNoManual: Value(pageNoManual),
      imagePath: imagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(imagePath),
      ocrText: Value(ocrText),
      tidy: tidy == null && nullToAbsent ? const Value.absent() : Value(tidy),
      untidiedLines: untidiedLines == null && nullToAbsent
          ? const Value.absent()
          : Value(untidiedLines),
      ocrLines: ocrLines == null && nullToAbsent
          ? const Value.absent()
          : Value(ocrLines),
      editedText: editedText == null && nullToAbsent
          ? const Value.absent()
          : Value(editedText),
      ocrStatus: Value(ocrStatus),
      createdAt: Value(createdAt),
    );
  }

  factory BookPage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookPage(
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<int>(json['bookId']),
      sortIndex: serializer.fromJson<int>(json['sortIndex']),
      printedPageNo: serializer.fromJson<int?>(json['printedPageNo']),
      isToc: serializer.fromJson<bool>(json['isToc']),
      pageNoManual: serializer.fromJson<bool>(json['pageNoManual']),
      imagePath: serializer.fromJson<String?>(json['imagePath']),
      ocrText: serializer.fromJson<String>(json['ocrText']),
      tidy: $PagesTable.$convertertidyn.fromJson(
        serializer.fromJson<String?>(json['tidy']),
      ),
      untidiedLines: serializer.fromJson<String?>(json['untidiedLines']),
      ocrLines: serializer.fromJson<String?>(json['ocrLines']),
      editedText: serializer.fromJson<String?>(json['editedText']),
      ocrStatus: $PagesTable.$converterocrStatus.fromJson(
        serializer.fromJson<String>(json['ocrStatus']),
      ),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<int>(bookId),
      'sortIndex': serializer.toJson<int>(sortIndex),
      'printedPageNo': serializer.toJson<int?>(printedPageNo),
      'isToc': serializer.toJson<bool>(isToc),
      'pageNoManual': serializer.toJson<bool>(pageNoManual),
      'imagePath': serializer.toJson<String?>(imagePath),
      'ocrText': serializer.toJson<String>(ocrText),
      'tidy': serializer.toJson<String?>(
        $PagesTable.$convertertidyn.toJson(tidy),
      ),
      'untidiedLines': serializer.toJson<String?>(untidiedLines),
      'ocrLines': serializer.toJson<String?>(ocrLines),
      'editedText': serializer.toJson<String?>(editedText),
      'ocrStatus': serializer.toJson<String>(
        $PagesTable.$converterocrStatus.toJson(ocrStatus),
      ),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  BookPage copyWith({
    int? id,
    int? bookId,
    int? sortIndex,
    Value<int?> printedPageNo = const Value.absent(),
    bool? isToc,
    bool? pageNoManual,
    Value<String?> imagePath = const Value.absent(),
    String? ocrText,
    Value<TidyState?> tidy = const Value.absent(),
    Value<String?> untidiedLines = const Value.absent(),
    Value<String?> ocrLines = const Value.absent(),
    Value<String?> editedText = const Value.absent(),
    OcrStatus? ocrStatus,
    DateTime? createdAt,
  }) => BookPage(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    sortIndex: sortIndex ?? this.sortIndex,
    printedPageNo: printedPageNo.present
        ? printedPageNo.value
        : this.printedPageNo,
    isToc: isToc ?? this.isToc,
    pageNoManual: pageNoManual ?? this.pageNoManual,
    imagePath: imagePath.present ? imagePath.value : this.imagePath,
    ocrText: ocrText ?? this.ocrText,
    tidy: tidy.present ? tidy.value : this.tidy,
    untidiedLines: untidiedLines.present
        ? untidiedLines.value
        : this.untidiedLines,
    ocrLines: ocrLines.present ? ocrLines.value : this.ocrLines,
    editedText: editedText.present ? editedText.value : this.editedText,
    ocrStatus: ocrStatus ?? this.ocrStatus,
    createdAt: createdAt ?? this.createdAt,
  );
  BookPage copyWithCompanion(PagesCompanion data) {
    return BookPage(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      sortIndex: data.sortIndex.present ? data.sortIndex.value : this.sortIndex,
      printedPageNo: data.printedPageNo.present
          ? data.printedPageNo.value
          : this.printedPageNo,
      isToc: data.isToc.present ? data.isToc.value : this.isToc,
      pageNoManual: data.pageNoManual.present
          ? data.pageNoManual.value
          : this.pageNoManual,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
      ocrText: data.ocrText.present ? data.ocrText.value : this.ocrText,
      tidy: data.tidy.present ? data.tidy.value : this.tidy,
      untidiedLines: data.untidiedLines.present
          ? data.untidiedLines.value
          : this.untidiedLines,
      ocrLines: data.ocrLines.present ? data.ocrLines.value : this.ocrLines,
      editedText: data.editedText.present
          ? data.editedText.value
          : this.editedText,
      ocrStatus: data.ocrStatus.present ? data.ocrStatus.value : this.ocrStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookPage(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('sortIndex: $sortIndex, ')
          ..write('printedPageNo: $printedPageNo, ')
          ..write('isToc: $isToc, ')
          ..write('pageNoManual: $pageNoManual, ')
          ..write('imagePath: $imagePath, ')
          ..write('ocrText: $ocrText, ')
          ..write('tidy: $tidy, ')
          ..write('untidiedLines: $untidiedLines, ')
          ..write('ocrLines: $ocrLines, ')
          ..write('editedText: $editedText, ')
          ..write('ocrStatus: $ocrStatus, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookId,
    sortIndex,
    printedPageNo,
    isToc,
    pageNoManual,
    imagePath,
    ocrText,
    tidy,
    untidiedLines,
    ocrLines,
    editedText,
    ocrStatus,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookPage &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.sortIndex == this.sortIndex &&
          other.printedPageNo == this.printedPageNo &&
          other.isToc == this.isToc &&
          other.pageNoManual == this.pageNoManual &&
          other.imagePath == this.imagePath &&
          other.ocrText == this.ocrText &&
          other.tidy == this.tidy &&
          other.untidiedLines == this.untidiedLines &&
          other.ocrLines == this.ocrLines &&
          other.editedText == this.editedText &&
          other.ocrStatus == this.ocrStatus &&
          other.createdAt == this.createdAt);
}

class PagesCompanion extends UpdateCompanion<BookPage> {
  final Value<int> id;
  final Value<int> bookId;
  final Value<int> sortIndex;
  final Value<int?> printedPageNo;
  final Value<bool> isToc;
  final Value<bool> pageNoManual;
  final Value<String?> imagePath;
  final Value<String> ocrText;
  final Value<TidyState?> tidy;
  final Value<String?> untidiedLines;
  final Value<String?> ocrLines;
  final Value<String?> editedText;
  final Value<OcrStatus> ocrStatus;
  final Value<DateTime> createdAt;
  const PagesCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.sortIndex = const Value.absent(),
    this.printedPageNo = const Value.absent(),
    this.isToc = const Value.absent(),
    this.pageNoManual = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.ocrText = const Value.absent(),
    this.tidy = const Value.absent(),
    this.untidiedLines = const Value.absent(),
    this.ocrLines = const Value.absent(),
    this.editedText = const Value.absent(),
    this.ocrStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  PagesCompanion.insert({
    this.id = const Value.absent(),
    required int bookId,
    required int sortIndex,
    this.printedPageNo = const Value.absent(),
    this.isToc = const Value.absent(),
    this.pageNoManual = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.ocrText = const Value.absent(),
    this.tidy = const Value.absent(),
    this.untidiedLines = const Value.absent(),
    this.ocrLines = const Value.absent(),
    this.editedText = const Value.absent(),
    this.ocrStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : bookId = Value(bookId),
       sortIndex = Value(sortIndex);
  static Insertable<BookPage> custom({
    Expression<int>? id,
    Expression<int>? bookId,
    Expression<int>? sortIndex,
    Expression<int>? printedPageNo,
    Expression<bool>? isToc,
    Expression<bool>? pageNoManual,
    Expression<String>? imagePath,
    Expression<String>? ocrText,
    Expression<String>? tidy,
    Expression<String>? untidiedLines,
    Expression<String>? ocrLines,
    Expression<String>? editedText,
    Expression<String>? ocrStatus,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (sortIndex != null) 'sort_index': sortIndex,
      if (printedPageNo != null) 'printed_page_no': printedPageNo,
      if (isToc != null) 'is_toc': isToc,
      if (pageNoManual != null) 'page_no_manual': pageNoManual,
      if (imagePath != null) 'image_path': imagePath,
      if (ocrText != null) 'ocr_text': ocrText,
      if (tidy != null) 'tidy': tidy,
      if (untidiedLines != null) 'untidied_lines': untidiedLines,
      if (ocrLines != null) 'ocr_lines': ocrLines,
      if (editedText != null) 'edited_text': editedText,
      if (ocrStatus != null) 'ocr_status': ocrStatus,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  PagesCompanion copyWith({
    Value<int>? id,
    Value<int>? bookId,
    Value<int>? sortIndex,
    Value<int?>? printedPageNo,
    Value<bool>? isToc,
    Value<bool>? pageNoManual,
    Value<String?>? imagePath,
    Value<String>? ocrText,
    Value<TidyState?>? tidy,
    Value<String?>? untidiedLines,
    Value<String?>? ocrLines,
    Value<String?>? editedText,
    Value<OcrStatus>? ocrStatus,
    Value<DateTime>? createdAt,
  }) {
    return PagesCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      sortIndex: sortIndex ?? this.sortIndex,
      printedPageNo: printedPageNo ?? this.printedPageNo,
      isToc: isToc ?? this.isToc,
      pageNoManual: pageNoManual ?? this.pageNoManual,
      imagePath: imagePath ?? this.imagePath,
      ocrText: ocrText ?? this.ocrText,
      tidy: tidy ?? this.tidy,
      untidiedLines: untidiedLines ?? this.untidiedLines,
      ocrLines: ocrLines ?? this.ocrLines,
      editedText: editedText ?? this.editedText,
      ocrStatus: ocrStatus ?? this.ocrStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<int>(bookId.value);
    }
    if (sortIndex.present) {
      map['sort_index'] = Variable<int>(sortIndex.value);
    }
    if (printedPageNo.present) {
      map['printed_page_no'] = Variable<int>(printedPageNo.value);
    }
    if (isToc.present) {
      map['is_toc'] = Variable<bool>(isToc.value);
    }
    if (pageNoManual.present) {
      map['page_no_manual'] = Variable<bool>(pageNoManual.value);
    }
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    if (ocrText.present) {
      map['ocr_text'] = Variable<String>(ocrText.value);
    }
    if (tidy.present) {
      map['tidy'] = Variable<String>(
        $PagesTable.$convertertidyn.toSql(tidy.value),
      );
    }
    if (untidiedLines.present) {
      map['untidied_lines'] = Variable<String>(untidiedLines.value);
    }
    if (ocrLines.present) {
      map['ocr_lines'] = Variable<String>(ocrLines.value);
    }
    if (editedText.present) {
      map['edited_text'] = Variable<String>(editedText.value);
    }
    if (ocrStatus.present) {
      map['ocr_status'] = Variable<String>(
        $PagesTable.$converterocrStatus.toSql(ocrStatus.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PagesCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('sortIndex: $sortIndex, ')
          ..write('printedPageNo: $printedPageNo, ')
          ..write('isToc: $isToc, ')
          ..write('pageNoManual: $pageNoManual, ')
          ..write('imagePath: $imagePath, ')
          ..write('ocrText: $ocrText, ')
          ..write('tidy: $tidy, ')
          ..write('untidiedLines: $untidiedLines, ')
          ..write('ocrLines: $ocrLines, ')
          ..write('editedText: $editedText, ')
          ..write('ocrStatus: $ocrStatus, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $BookmarksTable extends Bookmarks
    with TableInfo<$BookmarksTable, Bookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<int> bookId = GeneratedColumn<int>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES books (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES pages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [id, bookId, pageId, note, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<Bookmark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIdMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Bookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Bookmark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BookmarksTable createAlias(String alias) {
    return $BookmarksTable(attachedDatabase, alias);
  }
}

class Bookmark extends DataClass implements Insertable<Bookmark> {
  final int id;
  final int bookId;
  final int pageId;
  final String? note;
  final DateTime createdAt;
  const Bookmark({
    required this.id,
    required this.bookId,
    required this.pageId,
    this.note,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_id'] = Variable<int>(bookId);
    map['page_id'] = Variable<int>(pageId);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BookmarksCompanion toCompanion(bool nullToAbsent) {
    return BookmarksCompanion(
      id: Value(id),
      bookId: Value(bookId),
      pageId: Value(pageId),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory Bookmark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Bookmark(
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<int>(json['bookId']),
      pageId: serializer.fromJson<int>(json['pageId']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<int>(bookId),
      'pageId': serializer.toJson<int>(pageId),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Bookmark copyWith({
    int? id,
    int? bookId,
    int? pageId,
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
  }) => Bookmark(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    pageId: pageId ?? this.pageId,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
  );
  Bookmark copyWithCompanion(BookmarksCompanion data) {
    return Bookmark(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Bookmark(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageId: $pageId, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, bookId, pageId, note, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Bookmark &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.pageId == this.pageId &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class BookmarksCompanion extends UpdateCompanion<Bookmark> {
  final Value<int> id;
  final Value<int> bookId;
  final Value<int> pageId;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  const BookmarksCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BookmarksCompanion.insert({
    this.id = const Value.absent(),
    required int bookId,
    required int pageId,
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : bookId = Value(bookId),
       pageId = Value(pageId);
  static Insertable<Bookmark> custom({
    Expression<int>? id,
    Expression<int>? bookId,
    Expression<int>? pageId,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (pageId != null) 'page_id': pageId,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BookmarksCompanion copyWith({
    Value<int>? id,
    Value<int>? bookId,
    Value<int>? pageId,
    Value<String?>? note,
    Value<DateTime>? createdAt,
  }) {
    return BookmarksCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      pageId: pageId ?? this.pageId,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<int>(bookId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BookmarksCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageId: $pageId, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $HighlightsTable extends Highlights
    with TableInfo<$HighlightsTable, Highlight> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HighlightsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<int> bookId = GeneratedColumn<int>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES books (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES pages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startMeta = const VerificationMeta('start');
  @override
  late final GeneratedColumn<int> start = GeneratedColumn<int>(
    'start',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<int> color = GeneratedColumn<int>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    pageId,
    content,
    start,
    color,
    note,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'highlights';
  @override
  VerificationContext validateIntegrity(
    Insertable<Highlight> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pageIdMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('start')) {
      context.handle(
        _startMeta,
        start.isAcceptableOrUnknown(data['start']!, _startMeta),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Highlight map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Highlight(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_id'],
      )!,
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      )!,
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      start: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}color'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $HighlightsTable createAlias(String alias) {
    return $HighlightsTable(attachedDatabase, alias);
  }
}

class Highlight extends DataClass implements Insertable<Highlight> {
  final int id;
  final int bookId;
  final int pageId;
  final String content;
  final int start;

  /// Renk sırası (bkz. highlightColors).
  final int color;
  final String? note;
  final DateTime createdAt;
  const Highlight({
    required this.id,
    required this.bookId,
    required this.pageId,
    required this.content,
    required this.start,
    required this.color,
    this.note,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['book_id'] = Variable<int>(bookId);
    map['page_id'] = Variable<int>(pageId);
    map['content'] = Variable<String>(content);
    map['start'] = Variable<int>(start);
    map['color'] = Variable<int>(color);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  HighlightsCompanion toCompanion(bool nullToAbsent) {
    return HighlightsCompanion(
      id: Value(id),
      bookId: Value(bookId),
      pageId: Value(pageId),
      content: Value(content),
      start: Value(start),
      color: Value(color),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory Highlight.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Highlight(
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<int>(json['bookId']),
      pageId: serializer.fromJson<int>(json['pageId']),
      content: serializer.fromJson<String>(json['content']),
      start: serializer.fromJson<int>(json['start']),
      color: serializer.fromJson<int>(json['color']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<int>(bookId),
      'pageId': serializer.toJson<int>(pageId),
      'content': serializer.toJson<String>(content),
      'start': serializer.toJson<int>(start),
      'color': serializer.toJson<int>(color),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Highlight copyWith({
    int? id,
    int? bookId,
    int? pageId,
    String? content,
    int? start,
    int? color,
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
  }) => Highlight(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    pageId: pageId ?? this.pageId,
    content: content ?? this.content,
    start: start ?? this.start,
    color: color ?? this.color,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
  );
  Highlight copyWithCompanion(HighlightsCompanion data) {
    return Highlight(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      content: data.content.present ? data.content.value : this.content,
      start: data.start.present ? data.start.value : this.start,
      color: data.color.present ? data.color.value : this.color,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Highlight(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageId: $pageId, ')
          ..write('content: $content, ')
          ..write('start: $start, ')
          ..write('color: $color, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, bookId, pageId, content, start, color, note, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Highlight &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.pageId == this.pageId &&
          other.content == this.content &&
          other.start == this.start &&
          other.color == this.color &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class HighlightsCompanion extends UpdateCompanion<Highlight> {
  final Value<int> id;
  final Value<int> bookId;
  final Value<int> pageId;
  final Value<String> content;
  final Value<int> start;
  final Value<int> color;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  const HighlightsCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.content = const Value.absent(),
    this.start = const Value.absent(),
    this.color = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  HighlightsCompanion.insert({
    this.id = const Value.absent(),
    required int bookId,
    required int pageId,
    required String content,
    this.start = const Value.absent(),
    this.color = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : bookId = Value(bookId),
       pageId = Value(pageId),
       content = Value(content);
  static Insertable<Highlight> custom({
    Expression<int>? id,
    Expression<int>? bookId,
    Expression<int>? pageId,
    Expression<String>? content,
    Expression<int>? start,
    Expression<int>? color,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (pageId != null) 'page_id': pageId,
      if (content != null) 'content': content,
      if (start != null) 'start': start,
      if (color != null) 'color': color,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  HighlightsCompanion copyWith({
    Value<int>? id,
    Value<int>? bookId,
    Value<int>? pageId,
    Value<String>? content,
    Value<int>? start,
    Value<int>? color,
    Value<String?>? note,
    Value<DateTime>? createdAt,
  }) {
    return HighlightsCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      pageId: pageId ?? this.pageId,
      content: content ?? this.content,
      start: start ?? this.start,
      color: color ?? this.color,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<int>(bookId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (start.present) {
      map['start'] = Variable<int>(start.value);
    }
    if (color.present) {
      map['color'] = Variable<int>(color.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HighlightsCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageId: $pageId, ')
          ..write('content: $content, ')
          ..write('start: $start, ')
          ..write('color: $color, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $CardsTable extends Cards with TableInfo<$CardsTable, VocabCard> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<int> bookId = GeneratedColumn<int>(
    'book_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES books (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES pages (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _surfaceFormMeta = const VerificationMeta(
    'surfaceForm',
  );
  @override
  late final GeneratedColumn<String> surfaceForm = GeneratedColumn<String>(
    'surface_form',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lemmaMeta = const VerificationMeta('lemma');
  @override
  late final GeneratedColumn<String> lemma = GeneratedColumn<String>(
    'lemma',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceLanguageMeta = const VerificationMeta(
    'sourceLanguage',
  );
  @override
  late final GeneratedColumn<String> sourceLanguage = GeneratedColumn<String>(
    'source_language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('en'),
  );
  static const VerificationMeta _targetLanguageMeta = const VerificationMeta(
    'targetLanguage',
  );
  @override
  late final GeneratedColumn<String> targetLanguage = GeneratedColumn<String>(
    'target_language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('tr'),
  );
  static const VerificationMeta _meaningMeta = const VerificationMeta(
    'meaning',
  );
  @override
  late final GeneratedColumn<String> meaning = GeneratedColumn<String>(
    'meaning',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _contextSentenceMeta = const VerificationMeta(
    'contextSentence',
  );
  @override
  late final GeneratedColumn<String> contextSentence = GeneratedColumn<String>(
    'context_sentence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _exampleSourceMeta = const VerificationMeta(
    'exampleSource',
  );
  @override
  late final GeneratedColumn<String> exampleSource = GeneratedColumn<String>(
    'example_source',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _exampleTargetMeta = const VerificationMeta(
    'exampleTarget',
  );
  @override
  late final GeneratedColumn<String> exampleTarget = GeneratedColumn<String>(
    'example_target',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hintMeta = const VerificationMeta('hint');
  @override
  late final GeneratedColumn<String> hint = GeneratedColumn<String>(
    'hint',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('new'),
  );
  static const VerificationMeta _easeMeta = const VerificationMeta('ease');
  @override
  late final GeneratedColumn<double> ease = GeneratedColumn<double>(
    'ease',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(2.5),
  );
  static const VerificationMeta _intervalMeta = const VerificationMeta(
    'interval',
  );
  @override
  late final GeneratedColumn<int> interval = GeneratedColumn<int>(
    'interval',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _repetitionsMeta = const VerificationMeta(
    'repetitions',
  );
  @override
  late final GeneratedColumn<int> repetitions = GeneratedColumn<int>(
    'repetitions',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lapsesMeta = const VerificationMeta('lapses');
  @override
  late final GeneratedColumn<int> lapses = GeneratedColumn<int>(
    'lapses',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _dueAtMeta = const VerificationMeta('dueAt');
  @override
  late final GeneratedColumn<DateTime> dueAt = GeneratedColumn<DateTime>(
    'due_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastReviewedAtMeta = const VerificationMeta(
    'lastReviewedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastReviewedAt =
      GeneratedColumn<DateTime>(
        'last_reviewed_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    pageId,
    surfaceForm,
    lemma,
    sourceLanguage,
    targetLanguage,
    meaning,
    contextSentence,
    exampleSource,
    exampleTarget,
    hint,
    status,
    ease,
    interval,
    repetitions,
    lapses,
    dueAt,
    lastReviewedAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cards';
  @override
  VerificationContext validateIntegrity(
    Insertable<VocabCard> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    }
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    }
    if (data.containsKey('surface_form')) {
      context.handle(
        _surfaceFormMeta,
        surfaceForm.isAcceptableOrUnknown(
          data['surface_form']!,
          _surfaceFormMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_surfaceFormMeta);
    }
    if (data.containsKey('lemma')) {
      context.handle(
        _lemmaMeta,
        lemma.isAcceptableOrUnknown(data['lemma']!, _lemmaMeta),
      );
    } else if (isInserting) {
      context.missing(_lemmaMeta);
    }
    if (data.containsKey('source_language')) {
      context.handle(
        _sourceLanguageMeta,
        sourceLanguage.isAcceptableOrUnknown(
          data['source_language']!,
          _sourceLanguageMeta,
        ),
      );
    }
    if (data.containsKey('target_language')) {
      context.handle(
        _targetLanguageMeta,
        targetLanguage.isAcceptableOrUnknown(
          data['target_language']!,
          _targetLanguageMeta,
        ),
      );
    }
    if (data.containsKey('meaning')) {
      context.handle(
        _meaningMeta,
        meaning.isAcceptableOrUnknown(data['meaning']!, _meaningMeta),
      );
    } else if (isInserting) {
      context.missing(_meaningMeta);
    }
    if (data.containsKey('context_sentence')) {
      context.handle(
        _contextSentenceMeta,
        contextSentence.isAcceptableOrUnknown(
          data['context_sentence']!,
          _contextSentenceMeta,
        ),
      );
    }
    if (data.containsKey('example_source')) {
      context.handle(
        _exampleSourceMeta,
        exampleSource.isAcceptableOrUnknown(
          data['example_source']!,
          _exampleSourceMeta,
        ),
      );
    }
    if (data.containsKey('example_target')) {
      context.handle(
        _exampleTargetMeta,
        exampleTarget.isAcceptableOrUnknown(
          data['example_target']!,
          _exampleTargetMeta,
        ),
      );
    }
    if (data.containsKey('hint')) {
      context.handle(
        _hintMeta,
        hint.isAcceptableOrUnknown(data['hint']!, _hintMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('ease')) {
      context.handle(
        _easeMeta,
        ease.isAcceptableOrUnknown(data['ease']!, _easeMeta),
      );
    }
    if (data.containsKey('interval')) {
      context.handle(
        _intervalMeta,
        interval.isAcceptableOrUnknown(data['interval']!, _intervalMeta),
      );
    }
    if (data.containsKey('repetitions')) {
      context.handle(
        _repetitionsMeta,
        repetitions.isAcceptableOrUnknown(
          data['repetitions']!,
          _repetitionsMeta,
        ),
      );
    }
    if (data.containsKey('lapses')) {
      context.handle(
        _lapsesMeta,
        lapses.isAcceptableOrUnknown(data['lapses']!, _lapsesMeta),
      );
    }
    if (data.containsKey('due_at')) {
      context.handle(
        _dueAtMeta,
        dueAt.isAcceptableOrUnknown(data['due_at']!, _dueAtMeta),
      );
    }
    if (data.containsKey('last_reviewed_at')) {
      context.handle(
        _lastReviewedAtMeta,
        lastReviewedAt.isAcceptableOrUnknown(
          data['last_reviewed_at']!,
          _lastReviewedAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VocabCard map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VocabCard(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_id'],
      ),
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      ),
      surfaceForm: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}surface_form'],
      )!,
      lemma: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lemma'],
      )!,
      sourceLanguage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_language'],
      )!,
      targetLanguage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_language'],
      )!,
      meaning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meaning'],
      )!,
      contextSentence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}context_sentence'],
      ),
      exampleSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}example_source'],
      ),
      exampleTarget: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}example_target'],
      ),
      hint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hint'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      ease: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}ease'],
      )!,
      interval: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval'],
      )!,
      repetitions: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}repetitions'],
      )!,
      lapses: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lapses'],
      )!,
      dueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_at'],
      ),
      lastReviewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_reviewed_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $CardsTable createAlias(String alias) {
    return $CardsTable(attachedDatabase, alias);
  }
}

class VocabCard extends DataClass implements Insertable<VocabCard> {
  final int id;
  final int? bookId;
  final int? pageId;

  /// Kitapta geçtiği biçim (running).
  final String surfaceForm;

  /// Sözlükteki kökü (run).
  final String lemma;
  final String sourceLanguage;
  final String targetLanguage;
  final String meaning;
  final String? contextSentence;

  /// Anlam penceresinde seçilen örnek cümle ve çevirisi.
  final String? exampleSource;
  final String? exampleTarget;

  /// Kullanıcının kendi ipucu (çağrışım, benzetme).
  final String? hint;

  /// new, learning, known (eski alan; durum tekrar bilgisinden çıkarılır).
  final String status;
  final double ease;
  final int interval;
  final int repetitions;
  final int lapses;

  /// Bir sonraki tekrar günü; boşsa yeni kart, hemen sorulur.
  final DateTime? dueAt;
  final DateTime? lastReviewedAt;
  final DateTime createdAt;
  const VocabCard({
    required this.id,
    this.bookId,
    this.pageId,
    required this.surfaceForm,
    required this.lemma,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.meaning,
    this.contextSentence,
    this.exampleSource,
    this.exampleTarget,
    this.hint,
    required this.status,
    required this.ease,
    required this.interval,
    required this.repetitions,
    required this.lapses,
    this.dueAt,
    this.lastReviewedAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || bookId != null) {
      map['book_id'] = Variable<int>(bookId);
    }
    if (!nullToAbsent || pageId != null) {
      map['page_id'] = Variable<int>(pageId);
    }
    map['surface_form'] = Variable<String>(surfaceForm);
    map['lemma'] = Variable<String>(lemma);
    map['source_language'] = Variable<String>(sourceLanguage);
    map['target_language'] = Variable<String>(targetLanguage);
    map['meaning'] = Variable<String>(meaning);
    if (!nullToAbsent || contextSentence != null) {
      map['context_sentence'] = Variable<String>(contextSentence);
    }
    if (!nullToAbsent || exampleSource != null) {
      map['example_source'] = Variable<String>(exampleSource);
    }
    if (!nullToAbsent || exampleTarget != null) {
      map['example_target'] = Variable<String>(exampleTarget);
    }
    if (!nullToAbsent || hint != null) {
      map['hint'] = Variable<String>(hint);
    }
    map['status'] = Variable<String>(status);
    map['ease'] = Variable<double>(ease);
    map['interval'] = Variable<int>(interval);
    map['repetitions'] = Variable<int>(repetitions);
    map['lapses'] = Variable<int>(lapses);
    if (!nullToAbsent || dueAt != null) {
      map['due_at'] = Variable<DateTime>(dueAt);
    }
    if (!nullToAbsent || lastReviewedAt != null) {
      map['last_reviewed_at'] = Variable<DateTime>(lastReviewedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  CardsCompanion toCompanion(bool nullToAbsent) {
    return CardsCompanion(
      id: Value(id),
      bookId: bookId == null && nullToAbsent
          ? const Value.absent()
          : Value(bookId),
      pageId: pageId == null && nullToAbsent
          ? const Value.absent()
          : Value(pageId),
      surfaceForm: Value(surfaceForm),
      lemma: Value(lemma),
      sourceLanguage: Value(sourceLanguage),
      targetLanguage: Value(targetLanguage),
      meaning: Value(meaning),
      contextSentence: contextSentence == null && nullToAbsent
          ? const Value.absent()
          : Value(contextSentence),
      exampleSource: exampleSource == null && nullToAbsent
          ? const Value.absent()
          : Value(exampleSource),
      exampleTarget: exampleTarget == null && nullToAbsent
          ? const Value.absent()
          : Value(exampleTarget),
      hint: hint == null && nullToAbsent ? const Value.absent() : Value(hint),
      status: Value(status),
      ease: Value(ease),
      interval: Value(interval),
      repetitions: Value(repetitions),
      lapses: Value(lapses),
      dueAt: dueAt == null && nullToAbsent
          ? const Value.absent()
          : Value(dueAt),
      lastReviewedAt: lastReviewedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReviewedAt),
      createdAt: Value(createdAt),
    );
  }

  factory VocabCard.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VocabCard(
      id: serializer.fromJson<int>(json['id']),
      bookId: serializer.fromJson<int?>(json['bookId']),
      pageId: serializer.fromJson<int?>(json['pageId']),
      surfaceForm: serializer.fromJson<String>(json['surfaceForm']),
      lemma: serializer.fromJson<String>(json['lemma']),
      sourceLanguage: serializer.fromJson<String>(json['sourceLanguage']),
      targetLanguage: serializer.fromJson<String>(json['targetLanguage']),
      meaning: serializer.fromJson<String>(json['meaning']),
      contextSentence: serializer.fromJson<String?>(json['contextSentence']),
      exampleSource: serializer.fromJson<String?>(json['exampleSource']),
      exampleTarget: serializer.fromJson<String?>(json['exampleTarget']),
      hint: serializer.fromJson<String?>(json['hint']),
      status: serializer.fromJson<String>(json['status']),
      ease: serializer.fromJson<double>(json['ease']),
      interval: serializer.fromJson<int>(json['interval']),
      repetitions: serializer.fromJson<int>(json['repetitions']),
      lapses: serializer.fromJson<int>(json['lapses']),
      dueAt: serializer.fromJson<DateTime?>(json['dueAt']),
      lastReviewedAt: serializer.fromJson<DateTime?>(json['lastReviewedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bookId': serializer.toJson<int?>(bookId),
      'pageId': serializer.toJson<int?>(pageId),
      'surfaceForm': serializer.toJson<String>(surfaceForm),
      'lemma': serializer.toJson<String>(lemma),
      'sourceLanguage': serializer.toJson<String>(sourceLanguage),
      'targetLanguage': serializer.toJson<String>(targetLanguage),
      'meaning': serializer.toJson<String>(meaning),
      'contextSentence': serializer.toJson<String?>(contextSentence),
      'exampleSource': serializer.toJson<String?>(exampleSource),
      'exampleTarget': serializer.toJson<String?>(exampleTarget),
      'hint': serializer.toJson<String?>(hint),
      'status': serializer.toJson<String>(status),
      'ease': serializer.toJson<double>(ease),
      'interval': serializer.toJson<int>(interval),
      'repetitions': serializer.toJson<int>(repetitions),
      'lapses': serializer.toJson<int>(lapses),
      'dueAt': serializer.toJson<DateTime?>(dueAt),
      'lastReviewedAt': serializer.toJson<DateTime?>(lastReviewedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  VocabCard copyWith({
    int? id,
    Value<int?> bookId = const Value.absent(),
    Value<int?> pageId = const Value.absent(),
    String? surfaceForm,
    String? lemma,
    String? sourceLanguage,
    String? targetLanguage,
    String? meaning,
    Value<String?> contextSentence = const Value.absent(),
    Value<String?> exampleSource = const Value.absent(),
    Value<String?> exampleTarget = const Value.absent(),
    Value<String?> hint = const Value.absent(),
    String? status,
    double? ease,
    int? interval,
    int? repetitions,
    int? lapses,
    Value<DateTime?> dueAt = const Value.absent(),
    Value<DateTime?> lastReviewedAt = const Value.absent(),
    DateTime? createdAt,
  }) => VocabCard(
    id: id ?? this.id,
    bookId: bookId.present ? bookId.value : this.bookId,
    pageId: pageId.present ? pageId.value : this.pageId,
    surfaceForm: surfaceForm ?? this.surfaceForm,
    lemma: lemma ?? this.lemma,
    sourceLanguage: sourceLanguage ?? this.sourceLanguage,
    targetLanguage: targetLanguage ?? this.targetLanguage,
    meaning: meaning ?? this.meaning,
    contextSentence: contextSentence.present
        ? contextSentence.value
        : this.contextSentence,
    exampleSource: exampleSource.present
        ? exampleSource.value
        : this.exampleSource,
    exampleTarget: exampleTarget.present
        ? exampleTarget.value
        : this.exampleTarget,
    hint: hint.present ? hint.value : this.hint,
    status: status ?? this.status,
    ease: ease ?? this.ease,
    interval: interval ?? this.interval,
    repetitions: repetitions ?? this.repetitions,
    lapses: lapses ?? this.lapses,
    dueAt: dueAt.present ? dueAt.value : this.dueAt,
    lastReviewedAt: lastReviewedAt.present
        ? lastReviewedAt.value
        : this.lastReviewedAt,
    createdAt: createdAt ?? this.createdAt,
  );
  VocabCard copyWithCompanion(CardsCompanion data) {
    return VocabCard(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      surfaceForm: data.surfaceForm.present
          ? data.surfaceForm.value
          : this.surfaceForm,
      lemma: data.lemma.present ? data.lemma.value : this.lemma,
      sourceLanguage: data.sourceLanguage.present
          ? data.sourceLanguage.value
          : this.sourceLanguage,
      targetLanguage: data.targetLanguage.present
          ? data.targetLanguage.value
          : this.targetLanguage,
      meaning: data.meaning.present ? data.meaning.value : this.meaning,
      contextSentence: data.contextSentence.present
          ? data.contextSentence.value
          : this.contextSentence,
      exampleSource: data.exampleSource.present
          ? data.exampleSource.value
          : this.exampleSource,
      exampleTarget: data.exampleTarget.present
          ? data.exampleTarget.value
          : this.exampleTarget,
      hint: data.hint.present ? data.hint.value : this.hint,
      status: data.status.present ? data.status.value : this.status,
      ease: data.ease.present ? data.ease.value : this.ease,
      interval: data.interval.present ? data.interval.value : this.interval,
      repetitions: data.repetitions.present
          ? data.repetitions.value
          : this.repetitions,
      lapses: data.lapses.present ? data.lapses.value : this.lapses,
      dueAt: data.dueAt.present ? data.dueAt.value : this.dueAt,
      lastReviewedAt: data.lastReviewedAt.present
          ? data.lastReviewedAt.value
          : this.lastReviewedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VocabCard(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageId: $pageId, ')
          ..write('surfaceForm: $surfaceForm, ')
          ..write('lemma: $lemma, ')
          ..write('sourceLanguage: $sourceLanguage, ')
          ..write('targetLanguage: $targetLanguage, ')
          ..write('meaning: $meaning, ')
          ..write('contextSentence: $contextSentence, ')
          ..write('exampleSource: $exampleSource, ')
          ..write('exampleTarget: $exampleTarget, ')
          ..write('hint: $hint, ')
          ..write('status: $status, ')
          ..write('ease: $ease, ')
          ..write('interval: $interval, ')
          ..write('repetitions: $repetitions, ')
          ..write('lapses: $lapses, ')
          ..write('dueAt: $dueAt, ')
          ..write('lastReviewedAt: $lastReviewedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookId,
    pageId,
    surfaceForm,
    lemma,
    sourceLanguage,
    targetLanguage,
    meaning,
    contextSentence,
    exampleSource,
    exampleTarget,
    hint,
    status,
    ease,
    interval,
    repetitions,
    lapses,
    dueAt,
    lastReviewedAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VocabCard &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.pageId == this.pageId &&
          other.surfaceForm == this.surfaceForm &&
          other.lemma == this.lemma &&
          other.sourceLanguage == this.sourceLanguage &&
          other.targetLanguage == this.targetLanguage &&
          other.meaning == this.meaning &&
          other.contextSentence == this.contextSentence &&
          other.exampleSource == this.exampleSource &&
          other.exampleTarget == this.exampleTarget &&
          other.hint == this.hint &&
          other.status == this.status &&
          other.ease == this.ease &&
          other.interval == this.interval &&
          other.repetitions == this.repetitions &&
          other.lapses == this.lapses &&
          other.dueAt == this.dueAt &&
          other.lastReviewedAt == this.lastReviewedAt &&
          other.createdAt == this.createdAt);
}

class CardsCompanion extends UpdateCompanion<VocabCard> {
  final Value<int> id;
  final Value<int?> bookId;
  final Value<int?> pageId;
  final Value<String> surfaceForm;
  final Value<String> lemma;
  final Value<String> sourceLanguage;
  final Value<String> targetLanguage;
  final Value<String> meaning;
  final Value<String?> contextSentence;
  final Value<String?> exampleSource;
  final Value<String?> exampleTarget;
  final Value<String?> hint;
  final Value<String> status;
  final Value<double> ease;
  final Value<int> interval;
  final Value<int> repetitions;
  final Value<int> lapses;
  final Value<DateTime?> dueAt;
  final Value<DateTime?> lastReviewedAt;
  final Value<DateTime> createdAt;
  const CardsCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.pageId = const Value.absent(),
    this.surfaceForm = const Value.absent(),
    this.lemma = const Value.absent(),
    this.sourceLanguage = const Value.absent(),
    this.targetLanguage = const Value.absent(),
    this.meaning = const Value.absent(),
    this.contextSentence = const Value.absent(),
    this.exampleSource = const Value.absent(),
    this.exampleTarget = const Value.absent(),
    this.hint = const Value.absent(),
    this.status = const Value.absent(),
    this.ease = const Value.absent(),
    this.interval = const Value.absent(),
    this.repetitions = const Value.absent(),
    this.lapses = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.lastReviewedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  CardsCompanion.insert({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.pageId = const Value.absent(),
    required String surfaceForm,
    required String lemma,
    this.sourceLanguage = const Value.absent(),
    this.targetLanguage = const Value.absent(),
    required String meaning,
    this.contextSentence = const Value.absent(),
    this.exampleSource = const Value.absent(),
    this.exampleTarget = const Value.absent(),
    this.hint = const Value.absent(),
    this.status = const Value.absent(),
    this.ease = const Value.absent(),
    this.interval = const Value.absent(),
    this.repetitions = const Value.absent(),
    this.lapses = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.lastReviewedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : surfaceForm = Value(surfaceForm),
       lemma = Value(lemma),
       meaning = Value(meaning);
  static Insertable<VocabCard> custom({
    Expression<int>? id,
    Expression<int>? bookId,
    Expression<int>? pageId,
    Expression<String>? surfaceForm,
    Expression<String>? lemma,
    Expression<String>? sourceLanguage,
    Expression<String>? targetLanguage,
    Expression<String>? meaning,
    Expression<String>? contextSentence,
    Expression<String>? exampleSource,
    Expression<String>? exampleTarget,
    Expression<String>? hint,
    Expression<String>? status,
    Expression<double>? ease,
    Expression<int>? interval,
    Expression<int>? repetitions,
    Expression<int>? lapses,
    Expression<DateTime>? dueAt,
    Expression<DateTime>? lastReviewedAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (pageId != null) 'page_id': pageId,
      if (surfaceForm != null) 'surface_form': surfaceForm,
      if (lemma != null) 'lemma': lemma,
      if (sourceLanguage != null) 'source_language': sourceLanguage,
      if (targetLanguage != null) 'target_language': targetLanguage,
      if (meaning != null) 'meaning': meaning,
      if (contextSentence != null) 'context_sentence': contextSentence,
      if (exampleSource != null) 'example_source': exampleSource,
      if (exampleTarget != null) 'example_target': exampleTarget,
      if (hint != null) 'hint': hint,
      if (status != null) 'status': status,
      if (ease != null) 'ease': ease,
      if (interval != null) 'interval': interval,
      if (repetitions != null) 'repetitions': repetitions,
      if (lapses != null) 'lapses': lapses,
      if (dueAt != null) 'due_at': dueAt,
      if (lastReviewedAt != null) 'last_reviewed_at': lastReviewedAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  CardsCompanion copyWith({
    Value<int>? id,
    Value<int?>? bookId,
    Value<int?>? pageId,
    Value<String>? surfaceForm,
    Value<String>? lemma,
    Value<String>? sourceLanguage,
    Value<String>? targetLanguage,
    Value<String>? meaning,
    Value<String?>? contextSentence,
    Value<String?>? exampleSource,
    Value<String?>? exampleTarget,
    Value<String?>? hint,
    Value<String>? status,
    Value<double>? ease,
    Value<int>? interval,
    Value<int>? repetitions,
    Value<int>? lapses,
    Value<DateTime?>? dueAt,
    Value<DateTime?>? lastReviewedAt,
    Value<DateTime>? createdAt,
  }) {
    return CardsCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      pageId: pageId ?? this.pageId,
      surfaceForm: surfaceForm ?? this.surfaceForm,
      lemma: lemma ?? this.lemma,
      sourceLanguage: sourceLanguage ?? this.sourceLanguage,
      targetLanguage: targetLanguage ?? this.targetLanguage,
      meaning: meaning ?? this.meaning,
      contextSentence: contextSentence ?? this.contextSentence,
      exampleSource: exampleSource ?? this.exampleSource,
      exampleTarget: exampleTarget ?? this.exampleTarget,
      hint: hint ?? this.hint,
      status: status ?? this.status,
      ease: ease ?? this.ease,
      interval: interval ?? this.interval,
      repetitions: repetitions ?? this.repetitions,
      lapses: lapses ?? this.lapses,
      dueAt: dueAt ?? this.dueAt,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<int>(bookId.value);
    }
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (surfaceForm.present) {
      map['surface_form'] = Variable<String>(surfaceForm.value);
    }
    if (lemma.present) {
      map['lemma'] = Variable<String>(lemma.value);
    }
    if (sourceLanguage.present) {
      map['source_language'] = Variable<String>(sourceLanguage.value);
    }
    if (targetLanguage.present) {
      map['target_language'] = Variable<String>(targetLanguage.value);
    }
    if (meaning.present) {
      map['meaning'] = Variable<String>(meaning.value);
    }
    if (contextSentence.present) {
      map['context_sentence'] = Variable<String>(contextSentence.value);
    }
    if (exampleSource.present) {
      map['example_source'] = Variable<String>(exampleSource.value);
    }
    if (exampleTarget.present) {
      map['example_target'] = Variable<String>(exampleTarget.value);
    }
    if (hint.present) {
      map['hint'] = Variable<String>(hint.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (ease.present) {
      map['ease'] = Variable<double>(ease.value);
    }
    if (interval.present) {
      map['interval'] = Variable<int>(interval.value);
    }
    if (repetitions.present) {
      map['repetitions'] = Variable<int>(repetitions.value);
    }
    if (lapses.present) {
      map['lapses'] = Variable<int>(lapses.value);
    }
    if (dueAt.present) {
      map['due_at'] = Variable<DateTime>(dueAt.value);
    }
    if (lastReviewedAt.present) {
      map['last_reviewed_at'] = Variable<DateTime>(lastReviewedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CardsCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('pageId: $pageId, ')
          ..write('surfaceForm: $surfaceForm, ')
          ..write('lemma: $lemma, ')
          ..write('sourceLanguage: $sourceLanguage, ')
          ..write('targetLanguage: $targetLanguage, ')
          ..write('meaning: $meaning, ')
          ..write('contextSentence: $contextSentence, ')
          ..write('exampleSource: $exampleSource, ')
          ..write('exampleTarget: $exampleTarget, ')
          ..write('hint: $hint, ')
          ..write('status: $status, ')
          ..write('ease: $ease, ')
          ..write('interval: $interval, ')
          ..write('repetitions: $repetitions, ')
          ..write('lapses: $lapses, ')
          ..write('dueAt: $dueAt, ')
          ..write('lastReviewedAt: $lastReviewedAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $UserWordsTable extends UserWords
    with TableInfo<$UserWordsTable, UserWord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserWordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _wordMeta = const VerificationMeta('word');
  @override
  late final GeneratedColumn<String> word = GeneratedColumn<String>(
    'word',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceLanguageMeta = const VerificationMeta(
    'sourceLanguage',
  );
  @override
  late final GeneratedColumn<String> sourceLanguage = GeneratedColumn<String>(
    'source_language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('en'),
  );
  static const VerificationMeta _targetLanguageMeta = const VerificationMeta(
    'targetLanguage',
  );
  @override
  late final GeneratedColumn<String> targetLanguage = GeneratedColumn<String>(
    'target_language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('tr'),
  );
  static const VerificationMeta _meaningMeta = const VerificationMeta(
    'meaning',
  );
  @override
  late final GeneratedColumn<String> meaning = GeneratedColumn<String>(
    'meaning',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    word,
    sourceLanguage,
    targetLanguage,
    meaning,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_words';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserWord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('word')) {
      context.handle(
        _wordMeta,
        word.isAcceptableOrUnknown(data['word']!, _wordMeta),
      );
    } else if (isInserting) {
      context.missing(_wordMeta);
    }
    if (data.containsKey('source_language')) {
      context.handle(
        _sourceLanguageMeta,
        sourceLanguage.isAcceptableOrUnknown(
          data['source_language']!,
          _sourceLanguageMeta,
        ),
      );
    }
    if (data.containsKey('target_language')) {
      context.handle(
        _targetLanguageMeta,
        targetLanguage.isAcceptableOrUnknown(
          data['target_language']!,
          _targetLanguageMeta,
        ),
      );
    }
    if (data.containsKey('meaning')) {
      context.handle(
        _meaningMeta,
        meaning.isAcceptableOrUnknown(data['meaning']!, _meaningMeta),
      );
    } else if (isInserting) {
      context.missing(_meaningMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UserWord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserWord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      word: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}word'],
      )!,
      sourceLanguage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_language'],
      )!,
      targetLanguage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_language'],
      )!,
      meaning: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meaning'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $UserWordsTable createAlias(String alias) {
    return $UserWordsTable(attachedDatabase, alias);
  }
}

class UserWord extends DataClass implements Insertable<UserWord> {
  final int id;

  /// Küçük harfli kök.
  final String word;
  final String sourceLanguage;
  final String targetLanguage;

  /// Anlamlar "; " ile ayrılır.
  final String meaning;
  final DateTime createdAt;
  const UserWord({
    required this.id,
    required this.word,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.meaning,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['word'] = Variable<String>(word);
    map['source_language'] = Variable<String>(sourceLanguage);
    map['target_language'] = Variable<String>(targetLanguage);
    map['meaning'] = Variable<String>(meaning);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  UserWordsCompanion toCompanion(bool nullToAbsent) {
    return UserWordsCompanion(
      id: Value(id),
      word: Value(word),
      sourceLanguage: Value(sourceLanguage),
      targetLanguage: Value(targetLanguage),
      meaning: Value(meaning),
      createdAt: Value(createdAt),
    );
  }

  factory UserWord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserWord(
      id: serializer.fromJson<int>(json['id']),
      word: serializer.fromJson<String>(json['word']),
      sourceLanguage: serializer.fromJson<String>(json['sourceLanguage']),
      targetLanguage: serializer.fromJson<String>(json['targetLanguage']),
      meaning: serializer.fromJson<String>(json['meaning']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'word': serializer.toJson<String>(word),
      'sourceLanguage': serializer.toJson<String>(sourceLanguage),
      'targetLanguage': serializer.toJson<String>(targetLanguage),
      'meaning': serializer.toJson<String>(meaning),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  UserWord copyWith({
    int? id,
    String? word,
    String? sourceLanguage,
    String? targetLanguage,
    String? meaning,
    DateTime? createdAt,
  }) => UserWord(
    id: id ?? this.id,
    word: word ?? this.word,
    sourceLanguage: sourceLanguage ?? this.sourceLanguage,
    targetLanguage: targetLanguage ?? this.targetLanguage,
    meaning: meaning ?? this.meaning,
    createdAt: createdAt ?? this.createdAt,
  );
  UserWord copyWithCompanion(UserWordsCompanion data) {
    return UserWord(
      id: data.id.present ? data.id.value : this.id,
      word: data.word.present ? data.word.value : this.word,
      sourceLanguage: data.sourceLanguage.present
          ? data.sourceLanguage.value
          : this.sourceLanguage,
      targetLanguage: data.targetLanguage.present
          ? data.targetLanguage.value
          : this.targetLanguage,
      meaning: data.meaning.present ? data.meaning.value : this.meaning,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserWord(')
          ..write('id: $id, ')
          ..write('word: $word, ')
          ..write('sourceLanguage: $sourceLanguage, ')
          ..write('targetLanguage: $targetLanguage, ')
          ..write('meaning: $meaning, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, word, sourceLanguage, targetLanguage, meaning, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserWord &&
          other.id == this.id &&
          other.word == this.word &&
          other.sourceLanguage == this.sourceLanguage &&
          other.targetLanguage == this.targetLanguage &&
          other.meaning == this.meaning &&
          other.createdAt == this.createdAt);
}

class UserWordsCompanion extends UpdateCompanion<UserWord> {
  final Value<int> id;
  final Value<String> word;
  final Value<String> sourceLanguage;
  final Value<String> targetLanguage;
  final Value<String> meaning;
  final Value<DateTime> createdAt;
  const UserWordsCompanion({
    this.id = const Value.absent(),
    this.word = const Value.absent(),
    this.sourceLanguage = const Value.absent(),
    this.targetLanguage = const Value.absent(),
    this.meaning = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  UserWordsCompanion.insert({
    this.id = const Value.absent(),
    required String word,
    this.sourceLanguage = const Value.absent(),
    this.targetLanguage = const Value.absent(),
    required String meaning,
    this.createdAt = const Value.absent(),
  }) : word = Value(word),
       meaning = Value(meaning);
  static Insertable<UserWord> custom({
    Expression<int>? id,
    Expression<String>? word,
    Expression<String>? sourceLanguage,
    Expression<String>? targetLanguage,
    Expression<String>? meaning,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (word != null) 'word': word,
      if (sourceLanguage != null) 'source_language': sourceLanguage,
      if (targetLanguage != null) 'target_language': targetLanguage,
      if (meaning != null) 'meaning': meaning,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  UserWordsCompanion copyWith({
    Value<int>? id,
    Value<String>? word,
    Value<String>? sourceLanguage,
    Value<String>? targetLanguage,
    Value<String>? meaning,
    Value<DateTime>? createdAt,
  }) {
    return UserWordsCompanion(
      id: id ?? this.id,
      word: word ?? this.word,
      sourceLanguage: sourceLanguage ?? this.sourceLanguage,
      targetLanguage: targetLanguage ?? this.targetLanguage,
      meaning: meaning ?? this.meaning,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (word.present) {
      map['word'] = Variable<String>(word.value);
    }
    if (sourceLanguage.present) {
      map['source_language'] = Variable<String>(sourceLanguage.value);
    }
    if (targetLanguage.present) {
      map['target_language'] = Variable<String>(targetLanguage.value);
    }
    if (meaning.present) {
      map['meaning'] = Variable<String>(meaning.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserWordsCompanion(')
          ..write('id: $id, ')
          ..write('word: $word, ')
          ..write('sourceLanguage: $sourceLanguage, ')
          ..write('targetLanguage: $targetLanguage, ')
          ..write('meaning: $meaning, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $ActivityTable extends Activity
    with TableInfo<$ActivityTable, ActivityDay> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActivityTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _readSecondsMeta = const VerificationMeta(
    'readSeconds',
  );
  @override
  late final GeneratedColumn<int> readSeconds = GeneratedColumn<int>(
    'read_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _cardsReviewedMeta = const VerificationMeta(
    'cardsReviewed',
  );
  @override
  late final GeneratedColumn<int> cardsReviewed = GeneratedColumn<int>(
    'cards_reviewed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [day, readSeconds, cardsReviewed];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'activity';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActivityDay> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('read_seconds')) {
      context.handle(
        _readSecondsMeta,
        readSeconds.isAcceptableOrUnknown(
          data['read_seconds']!,
          _readSecondsMeta,
        ),
      );
    }
    if (data.containsKey('cards_reviewed')) {
      context.handle(
        _cardsReviewedMeta,
        cardsReviewed.isAcceptableOrUnknown(
          data['cards_reviewed']!,
          _cardsReviewedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  ActivityDay map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActivityDay(
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      readSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}read_seconds'],
      )!,
      cardsReviewed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cards_reviewed'],
      )!,
    );
  }

  @override
  $ActivityTable createAlias(String alias) {
    return $ActivityTable(attachedDatabase, alias);
  }
}

class ActivityDay extends DataClass implements Insertable<ActivityDay> {
  final String day;
  final int readSeconds;
  final int cardsReviewed;
  const ActivityDay({
    required this.day,
    required this.readSeconds,
    required this.cardsReviewed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    map['read_seconds'] = Variable<int>(readSeconds);
    map['cards_reviewed'] = Variable<int>(cardsReviewed);
    return map;
  }

  ActivityCompanion toCompanion(bool nullToAbsent) {
    return ActivityCompanion(
      day: Value(day),
      readSeconds: Value(readSeconds),
      cardsReviewed: Value(cardsReviewed),
    );
  }

  factory ActivityDay.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActivityDay(
      day: serializer.fromJson<String>(json['day']),
      readSeconds: serializer.fromJson<int>(json['readSeconds']),
      cardsReviewed: serializer.fromJson<int>(json['cardsReviewed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'readSeconds': serializer.toJson<int>(readSeconds),
      'cardsReviewed': serializer.toJson<int>(cardsReviewed),
    };
  }

  ActivityDay copyWith({String? day, int? readSeconds, int? cardsReviewed}) =>
      ActivityDay(
        day: day ?? this.day,
        readSeconds: readSeconds ?? this.readSeconds,
        cardsReviewed: cardsReviewed ?? this.cardsReviewed,
      );
  ActivityDay copyWithCompanion(ActivityCompanion data) {
    return ActivityDay(
      day: data.day.present ? data.day.value : this.day,
      readSeconds: data.readSeconds.present
          ? data.readSeconds.value
          : this.readSeconds,
      cardsReviewed: data.cardsReviewed.present
          ? data.cardsReviewed.value
          : this.cardsReviewed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActivityDay(')
          ..write('day: $day, ')
          ..write('readSeconds: $readSeconds, ')
          ..write('cardsReviewed: $cardsReviewed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, readSeconds, cardsReviewed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActivityDay &&
          other.day == this.day &&
          other.readSeconds == this.readSeconds &&
          other.cardsReviewed == this.cardsReviewed);
}

class ActivityCompanion extends UpdateCompanion<ActivityDay> {
  final Value<String> day;
  final Value<int> readSeconds;
  final Value<int> cardsReviewed;
  final Value<int> rowid;
  const ActivityCompanion({
    this.day = const Value.absent(),
    this.readSeconds = const Value.absent(),
    this.cardsReviewed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActivityCompanion.insert({
    required String day,
    this.readSeconds = const Value.absent(),
    this.cardsReviewed = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : day = Value(day);
  static Insertable<ActivityDay> custom({
    Expression<String>? day,
    Expression<int>? readSeconds,
    Expression<int>? cardsReviewed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (readSeconds != null) 'read_seconds': readSeconds,
      if (cardsReviewed != null) 'cards_reviewed': cardsReviewed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActivityCompanion copyWith({
    Value<String>? day,
    Value<int>? readSeconds,
    Value<int>? cardsReviewed,
    Value<int>? rowid,
  }) {
    return ActivityCompanion(
      day: day ?? this.day,
      readSeconds: readSeconds ?? this.readSeconds,
      cardsReviewed: cardsReviewed ?? this.cardsReviewed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (readSeconds.present) {
      map['read_seconds'] = Variable<int>(readSeconds.value);
    }
    if (cardsReviewed.present) {
      map['cards_reviewed'] = Variable<int>(cardsReviewed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActivityCompanion(')
          ..write('day: $day, ')
          ..write('readSeconds: $readSeconds, ')
          ..write('cardsReviewed: $cardsReviewed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings with TableInfo<$SettingsTable, Setting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<Setting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  Setting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Setting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class Setting extends DataClass implements Insertable<Setting> {
  final String key;
  final String value;
  const Setting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory Setting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Setting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  Setting copyWith({String? key, String? value}) =>
      Setting(key: key ?? this.key, value: value ?? this.value);
  Setting copyWithCompanion(SettingsCompanion data) {
    return Setting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Setting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Setting && other.key == this.key && other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<Setting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<Setting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PageReadsTable extends PageReads
    with TableInfo<$PageReadsTable, PageRead> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PageReadsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pageIdMeta = const VerificationMeta('pageId');
  @override
  late final GeneratedColumn<int> pageId = GeneratedColumn<int>(
    'page_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES pages (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<int> bookId = GeneratedColumn<int>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES books (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _secondsMeta = const VerificationMeta(
    'seconds',
  );
  @override
  late final GeneratedColumn<int> seconds = GeneratedColumn<int>(
    'seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _readAtMeta = const VerificationMeta('readAt');
  @override
  late final GeneratedColumn<DateTime> readAt = GeneratedColumn<DateTime>(
    'read_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [pageId, bookId, seconds, readAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'page_reads';
  @override
  VerificationContext validateIntegrity(
    Insertable<PageRead> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('page_id')) {
      context.handle(
        _pageIdMeta,
        pageId.isAcceptableOrUnknown(data['page_id']!, _pageIdMeta),
      );
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('seconds')) {
      context.handle(
        _secondsMeta,
        seconds.isAcceptableOrUnknown(data['seconds']!, _secondsMeta),
      );
    }
    if (data.containsKey('read_at')) {
      context.handle(
        _readAtMeta,
        readAt.isAcceptableOrUnknown(data['read_at']!, _readAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {pageId};
  @override
  PageRead map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PageRead(
      pageId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_id'],
      )!,
      seconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seconds'],
      )!,
      readAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}read_at'],
      ),
    );
  }

  @override
  $PageReadsTable createAlias(String alias) {
    return $PageReadsTable(attachedDatabase, alias);
  }
}

class PageRead extends DataClass implements Insertable<PageRead> {
  final int pageId;
  final int bookId;
  final int seconds;
  final DateTime? readAt;
  const PageRead({
    required this.pageId,
    required this.bookId,
    required this.seconds,
    this.readAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['page_id'] = Variable<int>(pageId);
    map['book_id'] = Variable<int>(bookId);
    map['seconds'] = Variable<int>(seconds);
    if (!nullToAbsent || readAt != null) {
      map['read_at'] = Variable<DateTime>(readAt);
    }
    return map;
  }

  PageReadsCompanion toCompanion(bool nullToAbsent) {
    return PageReadsCompanion(
      pageId: Value(pageId),
      bookId: Value(bookId),
      seconds: Value(seconds),
      readAt: readAt == null && nullToAbsent
          ? const Value.absent()
          : Value(readAt),
    );
  }

  factory PageRead.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PageRead(
      pageId: serializer.fromJson<int>(json['pageId']),
      bookId: serializer.fromJson<int>(json['bookId']),
      seconds: serializer.fromJson<int>(json['seconds']),
      readAt: serializer.fromJson<DateTime?>(json['readAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'pageId': serializer.toJson<int>(pageId),
      'bookId': serializer.toJson<int>(bookId),
      'seconds': serializer.toJson<int>(seconds),
      'readAt': serializer.toJson<DateTime?>(readAt),
    };
  }

  PageRead copyWith({
    int? pageId,
    int? bookId,
    int? seconds,
    Value<DateTime?> readAt = const Value.absent(),
  }) => PageRead(
    pageId: pageId ?? this.pageId,
    bookId: bookId ?? this.bookId,
    seconds: seconds ?? this.seconds,
    readAt: readAt.present ? readAt.value : this.readAt,
  );
  PageRead copyWithCompanion(PageReadsCompanion data) {
    return PageRead(
      pageId: data.pageId.present ? data.pageId.value : this.pageId,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      seconds: data.seconds.present ? data.seconds.value : this.seconds,
      readAt: data.readAt.present ? data.readAt.value : this.readAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PageRead(')
          ..write('pageId: $pageId, ')
          ..write('bookId: $bookId, ')
          ..write('seconds: $seconds, ')
          ..write('readAt: $readAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(pageId, bookId, seconds, readAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PageRead &&
          other.pageId == this.pageId &&
          other.bookId == this.bookId &&
          other.seconds == this.seconds &&
          other.readAt == this.readAt);
}

class PageReadsCompanion extends UpdateCompanion<PageRead> {
  final Value<int> pageId;
  final Value<int> bookId;
  final Value<int> seconds;
  final Value<DateTime?> readAt;
  const PageReadsCompanion({
    this.pageId = const Value.absent(),
    this.bookId = const Value.absent(),
    this.seconds = const Value.absent(),
    this.readAt = const Value.absent(),
  });
  PageReadsCompanion.insert({
    this.pageId = const Value.absent(),
    required int bookId,
    this.seconds = const Value.absent(),
    this.readAt = const Value.absent(),
  }) : bookId = Value(bookId);
  static Insertable<PageRead> custom({
    Expression<int>? pageId,
    Expression<int>? bookId,
    Expression<int>? seconds,
    Expression<DateTime>? readAt,
  }) {
    return RawValuesInsertable({
      if (pageId != null) 'page_id': pageId,
      if (bookId != null) 'book_id': bookId,
      if (seconds != null) 'seconds': seconds,
      if (readAt != null) 'read_at': readAt,
    });
  }

  PageReadsCompanion copyWith({
    Value<int>? pageId,
    Value<int>? bookId,
    Value<int>? seconds,
    Value<DateTime?>? readAt,
  }) {
    return PageReadsCompanion(
      pageId: pageId ?? this.pageId,
      bookId: bookId ?? this.bookId,
      seconds: seconds ?? this.seconds,
      readAt: readAt ?? this.readAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (pageId.present) {
      map['page_id'] = Variable<int>(pageId.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<int>(bookId.value);
    }
    if (seconds.present) {
      map['seconds'] = Variable<int>(seconds.value);
    }
    if (readAt.present) {
      map['read_at'] = Variable<DateTime>(readAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PageReadsCompanion(')
          ..write('pageId: $pageId, ')
          ..write('bookId: $bookId, ')
          ..write('seconds: $seconds, ')
          ..write('readAt: $readAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $BooksTable books = $BooksTable(this);
  late final $PagesTable pages = $PagesTable(this);
  late final $BookmarksTable bookmarks = $BookmarksTable(this);
  late final $HighlightsTable highlights = $HighlightsTable(this);
  late final $CardsTable cards = $CardsTable(this);
  late final $UserWordsTable userWords = $UserWordsTable(this);
  late final $ActivityTable activity = $ActivityTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $PageReadsTable pageReads = $PageReadsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    books,
    pages,
    bookmarks,
    highlights,
    cards,
    userWords,
    activity,
    settings,
    pageReads,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('pages', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('bookmarks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('bookmarks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('highlights', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('highlights', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('cards', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('cards', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'pages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('page_reads', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('page_reads', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$BooksTableCreateCompanionBuilder = BooksCompanion Function({
  Value<int> id,
  required String title,
  Value<String> author,
  Value<String?> coverPath,
  Value<String?> backCoverPath,
  Value<String?> spinePath,
  Value<int?> shelf,
  Value<int?> shelfOrder,
  Value<int?> stackedOn,
  Value<double?> shelfX,
  Value<int?> shelfLean,
  Value<double?> canvasAspect,
  Value<double?> canvasLine,
  Value<String> language,
  Value<int?> totalPages,
  Value<ScanStatus> scanStatus,
  Value<int?> lastReadPageId,
  Value<int?> lastReadOffset,
  Value<DateTime> createdAt,
  Value<DateTime?> lastReadAt,
});
typedef $$BooksTableUpdateCompanionBuilder = BooksCompanion Function({
  Value<int> id,
  Value<String> title,
  Value<String> author,
  Value<String?> coverPath,
  Value<String?> backCoverPath,
  Value<String?> spinePath,
  Value<int?> shelf,
  Value<int?> shelfOrder,
  Value<int?> stackedOn,
  Value<double?> shelfX,
  Value<int?> shelfLean,
  Value<double?> canvasAspect,
  Value<double?> canvasLine,
  Value<String> language,
  Value<int?> totalPages,
  Value<ScanStatus> scanStatus,
  Value<int?> lastReadPageId,
  Value<int?> lastReadOffset,
  Value<DateTime> createdAt,
  Value<DateTime?> lastReadAt,
});

final class $$BooksTableReferences
    extends BaseReferences<_$AppDatabase, $BooksTable, Book> {
  $$BooksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PagesTable, List<BookPage>> _pagesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.pages,
    aliasName: 'books__id__pages__book_id',
  );

  $$PagesTableProcessedTableManager get pagesRefs {
    final manager = $$PagesTableTableManager(
      $_db,
      $_db.pages,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_pagesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$BookmarksTable, List<Bookmark>>
  _bookmarksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.bookmarks,
    aliasName: 'books__id__bookmarks__book_id',
  );

  $$BookmarksTableProcessedTableManager get bookmarksRefs {
    final manager = $$BookmarksTableTableManager(
      $_db,
      $_db.bookmarks,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_bookmarksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$HighlightsTable, List<Highlight>>
  _highlightsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.highlights,
    aliasName: 'books__id__highlights__book_id',
  );

  $$HighlightsTableProcessedTableManager get highlightsRefs {
    final manager = $$HighlightsTableTableManager(
      $_db,
      $_db.highlights,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_highlightsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CardsTable, List<VocabCard>> _cardsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.cards,
    aliasName: 'books__id__cards__book_id',
  );

  $$CardsTableProcessedTableManager get cardsRefs {
    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_cardsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PageReadsTable, List<PageRead>>
  _pageReadsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.pageReads,
    aliasName: 'books__id__page_reads__book_id',
  );

  $$PageReadsTableProcessedTableManager get pageReadsRefs {
    final manager = $$PageReadsTableTableManager(
      $_db,
      $_db.pageReads,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_pageReadsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$BooksTableFilterComposer extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backCoverPath => $composableBuilder(
    column: $table.backCoverPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get spinePath => $composableBuilder(
    column: $table.spinePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get shelf => $composableBuilder(
    column: $table.shelf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get shelfOrder => $composableBuilder(
    column: $table.shelfOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stackedOn => $composableBuilder(
    column: $table.stackedOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get shelfX => $composableBuilder(
    column: $table.shelfX,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get shelfLean => $composableBuilder(
    column: $table.shelfLean,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get canvasAspect => $composableBuilder(
    column: $table.canvasAspect,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get canvasLine => $composableBuilder(
    column: $table.canvasLine,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ScanStatus, ScanStatus, String>
  get scanStatus => $composableBuilder(
    column: $table.scanStatus,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get lastReadPageId => $composableBuilder(
    column: $table.lastReadPageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastReadOffset => $composableBuilder(
    column: $table.lastReadOffset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastReadAt => $composableBuilder(
    column: $table.lastReadAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> pagesRefs(
    Expression<bool> Function($$PagesTableFilterComposer f) f,
  ) {
    final $$PagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableFilterComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> bookmarksRefs(
    Expression<bool> Function($$BookmarksTableFilterComposer f) f,
  ) {
    final $$BookmarksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bookmarks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BookmarksTableFilterComposer(
            $db: $db,
            $table: $db.bookmarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> highlightsRefs(
    Expression<bool> Function($$HighlightsTableFilterComposer f) f,
  ) {
    final $$HighlightsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.highlights,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HighlightsTableFilterComposer(
            $db: $db,
            $table: $db.highlights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> cardsRefs(
    Expression<bool> Function($$CardsTableFilterComposer f) f,
  ) {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> pageReadsRefs(
    Expression<bool> Function($$PageReadsTableFilterComposer f) f,
  ) {
    final $$PageReadsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pageReads,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PageReadsTableFilterComposer(
            $db: $db,
            $table: $db.pageReads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BooksTableOrderingComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backCoverPath => $composableBuilder(
    column: $table.backCoverPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spinePath => $composableBuilder(
    column: $table.spinePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get shelf => $composableBuilder(
    column: $table.shelf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get shelfOrder => $composableBuilder(
    column: $table.shelfOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stackedOn => $composableBuilder(
    column: $table.stackedOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get shelfX => $composableBuilder(
    column: $table.shelfX,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get shelfLean => $composableBuilder(
    column: $table.shelfLean,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get canvasAspect => $composableBuilder(
    column: $table.canvasAspect,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get canvasLine => $composableBuilder(
    column: $table.canvasLine,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scanStatus => $composableBuilder(
    column: $table.scanStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastReadPageId => $composableBuilder(
    column: $table.lastReadPageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastReadOffset => $composableBuilder(
    column: $table.lastReadOffset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastReadAt => $composableBuilder(
    column: $table.lastReadAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BooksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get coverPath =>
      $composableBuilder(column: $table.coverPath, builder: (column) => column);

  GeneratedColumn<String> get backCoverPath => $composableBuilder(
    column: $table.backCoverPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get spinePath =>
      $composableBuilder(column: $table.spinePath, builder: (column) => column);

  GeneratedColumn<int> get shelf =>
      $composableBuilder(column: $table.shelf, builder: (column) => column);

  GeneratedColumn<int> get shelfOrder => $composableBuilder(
    column: $table.shelfOrder,
    builder: (column) => column,
  );

  GeneratedColumn<int> get stackedOn =>
      $composableBuilder(column: $table.stackedOn, builder: (column) => column);

  GeneratedColumn<double> get shelfX =>
      $composableBuilder(column: $table.shelfX, builder: (column) => column);

  GeneratedColumn<int> get shelfLean =>
      $composableBuilder(column: $table.shelfLean, builder: (column) => column);

  GeneratedColumn<double> get canvasAspect => $composableBuilder(
    column: $table.canvasAspect,
    builder: (column) => column,
  );

  GeneratedColumn<double> get canvasLine => $composableBuilder(
    column: $table.canvasLine,
    builder: (column) => column,
  );

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ScanStatus, String> get scanStatus =>
      $composableBuilder(
        column: $table.scanStatus,
        builder: (column) => column,
      );

  GeneratedColumn<int> get lastReadPageId => $composableBuilder(
    column: $table.lastReadPageId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastReadOffset => $composableBuilder(
    column: $table.lastReadOffset,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastReadAt => $composableBuilder(
    column: $table.lastReadAt,
    builder: (column) => column,
  );

  Expression<T> pagesRefs<T extends Object>(
    Expression<T> Function($$PagesTableAnnotationComposer a) f,
  ) {
    final $$PagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableAnnotationComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> bookmarksRefs<T extends Object>(
    Expression<T> Function($$BookmarksTableAnnotationComposer a) f,
  ) {
    final $$BookmarksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bookmarks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BookmarksTableAnnotationComposer(
            $db: $db,
            $table: $db.bookmarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> highlightsRefs<T extends Object>(
    Expression<T> Function($$HighlightsTableAnnotationComposer a) f,
  ) {
    final $$HighlightsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.highlights,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HighlightsTableAnnotationComposer(
            $db: $db,
            $table: $db.highlights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> cardsRefs<T extends Object>(
    Expression<T> Function($$CardsTableAnnotationComposer a) f,
  ) {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> pageReadsRefs<T extends Object>(
    Expression<T> Function($$PageReadsTableAnnotationComposer a) f,
  ) {
    final $$PageReadsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pageReads,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PageReadsTableAnnotationComposer(
            $db: $db,
            $table: $db.pageReads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BooksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BooksTable,
          Book,
          $$BooksTableFilterComposer,
          $$BooksTableOrderingComposer,
          $$BooksTableAnnotationComposer,
          $$BooksTableCreateCompanionBuilder,
          $$BooksTableUpdateCompanionBuilder,
          (Book, $$BooksTableReferences),
          Book,
          PrefetchHooks Function({
            bool pagesRefs,
            bool bookmarksRefs,
            bool highlightsRefs,
            bool cardsRefs,
            bool pageReadsRefs,
          })
        > {
  $$BooksTableTableManager(_$AppDatabase db, $BooksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> author = const Value.absent(),
                Value<String?> coverPath = const Value.absent(),
                Value<String?> backCoverPath = const Value.absent(),
                Value<String?> spinePath = const Value.absent(),
                Value<int?> shelf = const Value.absent(),
                Value<int?> shelfOrder = const Value.absent(),
                Value<int?> stackedOn = const Value.absent(),
                Value<double?> shelfX = const Value.absent(),
                Value<int?> shelfLean = const Value.absent(),
                Value<double?> canvasAspect = const Value.absent(),
                Value<double?> canvasLine = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<int?> totalPages = const Value.absent(),
                Value<ScanStatus> scanStatus = const Value.absent(),
                Value<int?> lastReadPageId = const Value.absent(),
                Value<int?> lastReadOffset = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> lastReadAt = const Value.absent(),
              }) => BooksCompanion(
                id: id,
                title: title,
                author: author,
                coverPath: coverPath,
                backCoverPath: backCoverPath,
                spinePath: spinePath,
                shelf: shelf,
                shelfOrder: shelfOrder,
                stackedOn: stackedOn,
                shelfX: shelfX,
                shelfLean: shelfLean,
                canvasAspect: canvasAspect,
                canvasLine: canvasLine,
                language: language,
                totalPages: totalPages,
                scanStatus: scanStatus,
                lastReadPageId: lastReadPageId,
                lastReadOffset: lastReadOffset,
                createdAt: createdAt,
                lastReadAt: lastReadAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                Value<String> author = const Value.absent(),
                Value<String?> coverPath = const Value.absent(),
                Value<String?> backCoverPath = const Value.absent(),
                Value<String?> spinePath = const Value.absent(),
                Value<int?> shelf = const Value.absent(),
                Value<int?> shelfOrder = const Value.absent(),
                Value<int?> stackedOn = const Value.absent(),
                Value<double?> shelfX = const Value.absent(),
                Value<int?> shelfLean = const Value.absent(),
                Value<double?> canvasAspect = const Value.absent(),
                Value<double?> canvasLine = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<int?> totalPages = const Value.absent(),
                Value<ScanStatus> scanStatus = const Value.absent(),
                Value<int?> lastReadPageId = const Value.absent(),
                Value<int?> lastReadOffset = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> lastReadAt = const Value.absent(),
              }) => BooksCompanion.insert(
                id: id,
                title: title,
                author: author,
                coverPath: coverPath,
                backCoverPath: backCoverPath,
                spinePath: spinePath,
                shelf: shelf,
                shelfOrder: shelfOrder,
                stackedOn: stackedOn,
                shelfX: shelfX,
                shelfLean: shelfLean,
                canvasAspect: canvasAspect,
                canvasLine: canvasLine,
                language: language,
                totalPages: totalPages,
                scanStatus: scanStatus,
                lastReadPageId: lastReadPageId,
                lastReadOffset: lastReadOffset,
                createdAt: createdAt,
                lastReadAt: lastReadAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BooksTable, Book>(table),
                  $$BooksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                pagesRefs = false,
                bookmarksRefs = false,
                highlightsRefs = false,
                cardsRefs = false,
                pageReadsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (pagesRefs) db.pages,
                    if (bookmarksRefs) db.bookmarks,
                    if (highlightsRefs) db.highlights,
                    if (cardsRefs) db.cards,
                    if (pageReadsRefs) db.pageReads,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (pagesRefs)
                        await $_getPrefetchedDataByColumns<
                          Book,
                          $BooksTable,
                          BookPage,
                          $PagesTable
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._pagesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(db, table, p0).pagesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'book_id',
                          typedResults: items,
                        ),
                      if (bookmarksRefs)
                        await $_getPrefetchedDataByColumns<
                          Book,
                          $BooksTable,
                          Bookmark,
                          $BookmarksTable
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._bookmarksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).bookmarksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'book_id',
                          typedResults: items,
                        ),
                      if (highlightsRefs)
                        await $_getPrefetchedDataByColumns<
                          Book,
                          $BooksTable,
                          Highlight,
                          $HighlightsTable
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._highlightsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).highlightsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'book_id',
                          typedResults: items,
                        ),
                      if (cardsRefs)
                        await $_getPrefetchedDataByColumns<
                          Book,
                          $BooksTable,
                          VocabCard,
                          $CardsTable
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._cardsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(db, table, p0).cardsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'book_id',
                          typedResults: items,
                        ),
                      if (pageReadsRefs)
                        await $_getPrefetchedDataByColumns<
                          Book,
                          $BooksTable,
                          PageRead,
                          $PageReadsTable
                        >(
                          currentTable: table,
                          referencedTable: $$BooksTableReferences
                              ._pageReadsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$BooksTableReferences(
                                db,
                                table,
                                p0,
                              ).pageReadsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'book_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$BooksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BooksTable,
      Book,
      $$BooksTableFilterComposer,
      $$BooksTableOrderingComposer,
      $$BooksTableAnnotationComposer,
      $$BooksTableCreateCompanionBuilder,
      $$BooksTableUpdateCompanionBuilder,
      (Book, $$BooksTableReferences),
      Book,
      PrefetchHooks Function({
        bool pagesRefs,
        bool bookmarksRefs,
        bool highlightsRefs,
        bool cardsRefs,
        bool pageReadsRefs,
      })
    >;
typedef $$PagesTableCreateCompanionBuilder = PagesCompanion Function({
  Value<int> id,
  required int bookId,
  required int sortIndex,
  Value<int?> printedPageNo,
  Value<bool> isToc,
  Value<bool> pageNoManual,
  Value<String?> imagePath,
  Value<String> ocrText,
  Value<TidyState?> tidy,
  Value<String?> untidiedLines,
  Value<String?> ocrLines,
  Value<String?> editedText,
  Value<OcrStatus> ocrStatus,
  Value<DateTime> createdAt,
});
typedef $$PagesTableUpdateCompanionBuilder = PagesCompanion Function({
  Value<int> id,
  Value<int> bookId,
  Value<int> sortIndex,
  Value<int?> printedPageNo,
  Value<bool> isToc,
  Value<bool> pageNoManual,
  Value<String?> imagePath,
  Value<String> ocrText,
  Value<TidyState?> tidy,
  Value<String?> untidiedLines,
  Value<String?> ocrLines,
  Value<String?> editedText,
  Value<OcrStatus> ocrStatus,
  Value<DateTime> createdAt,
});

final class $$PagesTableReferences
    extends BaseReferences<_$AppDatabase, $PagesTable, BookPage> {
  $$PagesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('pages__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<int>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$BookmarksTable, List<Bookmark>>
  _bookmarksRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.bookmarks,
    aliasName: 'pages__id__bookmarks__page_id',
  );

  $$BookmarksTableProcessedTableManager get bookmarksRefs {
    final manager = $$BookmarksTableTableManager(
      $_db,
      $_db.bookmarks,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_bookmarksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$HighlightsTable, List<Highlight>>
  _highlightsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.highlights,
    aliasName: 'pages__id__highlights__page_id',
  );

  $$HighlightsTableProcessedTableManager get highlightsRefs {
    final manager = $$HighlightsTableTableManager(
      $_db,
      $_db.highlights,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_highlightsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CardsTable, List<VocabCard>> _cardsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.cards,
    aliasName: 'pages__id__cards__page_id',
  );

  $$CardsTableProcessedTableManager get cardsRefs {
    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_cardsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$PageReadsTable, List<PageRead>>
  _pageReadsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.pageReads,
    aliasName: 'pages__id__page_reads__page_id',
  );

  $$PageReadsTableProcessedTableManager get pageReadsRefs {
    final manager = $$PageReadsTableTableManager(
      $_db,
      $_db.pageReads,
    ).filter((f) => f.pageId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_pageReadsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PagesTableFilterComposer extends Composer<_$AppDatabase, $PagesTable> {
  $$PagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get printedPageNo => $composableBuilder(
    column: $table.printedPageNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isToc => $composableBuilder(
    column: $table.isToc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get pageNoManual => $composableBuilder(
    column: $table.pageNoManual,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ocrText => $composableBuilder(
    column: $table.ocrText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TidyState?, TidyState, String> get tidy =>
      $composableBuilder(
        column: $table.tidy,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get untidiedLines => $composableBuilder(
    column: $table.untidiedLines,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ocrLines => $composableBuilder(
    column: $table.ocrLines,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get editedText => $composableBuilder(
    column: $table.editedText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<OcrStatus, OcrStatus, String> get ocrStatus =>
      $composableBuilder(
        column: $table.ocrStatus,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> bookmarksRefs(
    Expression<bool> Function($$BookmarksTableFilterComposer f) f,
  ) {
    final $$BookmarksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bookmarks,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BookmarksTableFilterComposer(
            $db: $db,
            $table: $db.bookmarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> highlightsRefs(
    Expression<bool> Function($$HighlightsTableFilterComposer f) f,
  ) {
    final $$HighlightsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.highlights,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HighlightsTableFilterComposer(
            $db: $db,
            $table: $db.highlights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> cardsRefs(
    Expression<bool> Function($$CardsTableFilterComposer f) f,
  ) {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> pageReadsRefs(
    Expression<bool> Function($$PageReadsTableFilterComposer f) f,
  ) {
    final $$PageReadsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pageReads,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PageReadsTableFilterComposer(
            $db: $db,
            $table: $db.pageReads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PagesTableOrderingComposer
    extends Composer<_$AppDatabase, $PagesTable> {
  $$PagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortIndex => $composableBuilder(
    column: $table.sortIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get printedPageNo => $composableBuilder(
    column: $table.printedPageNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isToc => $composableBuilder(
    column: $table.isToc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get pageNoManual => $composableBuilder(
    column: $table.pageNoManual,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ocrText => $composableBuilder(
    column: $table.ocrText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tidy => $composableBuilder(
    column: $table.tidy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get untidiedLines => $composableBuilder(
    column: $table.untidiedLines,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ocrLines => $composableBuilder(
    column: $table.ocrLines,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get editedText => $composableBuilder(
    column: $table.editedText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ocrStatus => $composableBuilder(
    column: $table.ocrStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PagesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PagesTable> {
  $$PagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get sortIndex =>
      $composableBuilder(column: $table.sortIndex, builder: (column) => column);

  GeneratedColumn<int> get printedPageNo => $composableBuilder(
    column: $table.printedPageNo,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isToc =>
      $composableBuilder(column: $table.isToc, builder: (column) => column);

  GeneratedColumn<bool> get pageNoManual => $composableBuilder(
    column: $table.pageNoManual,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);

  GeneratedColumn<String> get ocrText =>
      $composableBuilder(column: $table.ocrText, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TidyState?, String> get tidy =>
      $composableBuilder(column: $table.tidy, builder: (column) => column);

  GeneratedColumn<String> get untidiedLines => $composableBuilder(
    column: $table.untidiedLines,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ocrLines =>
      $composableBuilder(column: $table.ocrLines, builder: (column) => column);

  GeneratedColumn<String> get editedText => $composableBuilder(
    column: $table.editedText,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<OcrStatus, String> get ocrStatus =>
      $composableBuilder(column: $table.ocrStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> bookmarksRefs<T extends Object>(
    Expression<T> Function($$BookmarksTableAnnotationComposer a) f,
  ) {
    final $$BookmarksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.bookmarks,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BookmarksTableAnnotationComposer(
            $db: $db,
            $table: $db.bookmarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> highlightsRefs<T extends Object>(
    Expression<T> Function($$HighlightsTableAnnotationComposer a) f,
  ) {
    final $$HighlightsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.highlights,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HighlightsTableAnnotationComposer(
            $db: $db,
            $table: $db.highlights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> cardsRefs<T extends Object>(
    Expression<T> Function($$CardsTableAnnotationComposer a) f,
  ) {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> pageReadsRefs<T extends Object>(
    Expression<T> Function($$PageReadsTableAnnotationComposer a) f,
  ) {
    final $$PageReadsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pageReads,
      getReferencedColumn: (t) => t.pageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PageReadsTableAnnotationComposer(
            $db: $db,
            $table: $db.pageReads,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PagesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PagesTable,
          BookPage,
          $$PagesTableFilterComposer,
          $$PagesTableOrderingComposer,
          $$PagesTableAnnotationComposer,
          $$PagesTableCreateCompanionBuilder,
          $$PagesTableUpdateCompanionBuilder,
          (BookPage, $$PagesTableReferences),
          BookPage,
          PrefetchHooks Function({
            bool bookId,
            bool bookmarksRefs,
            bool highlightsRefs,
            bool cardsRefs,
            bool pageReadsRefs,
          })
        > {
  $$PagesTableTableManager(_$AppDatabase db, $PagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> bookId = const Value.absent(),
                Value<int> sortIndex = const Value.absent(),
                Value<int?> printedPageNo = const Value.absent(),
                Value<bool> isToc = const Value.absent(),
                Value<bool> pageNoManual = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<String> ocrText = const Value.absent(),
                Value<TidyState?> tidy = const Value.absent(),
                Value<String?> untidiedLines = const Value.absent(),
                Value<String?> ocrLines = const Value.absent(),
                Value<String?> editedText = const Value.absent(),
                Value<OcrStatus> ocrStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PagesCompanion(
                id: id,
                bookId: bookId,
                sortIndex: sortIndex,
                printedPageNo: printedPageNo,
                isToc: isToc,
                pageNoManual: pageNoManual,
                imagePath: imagePath,
                ocrText: ocrText,
                tidy: tidy,
                untidiedLines: untidiedLines,
                ocrLines: ocrLines,
                editedText: editedText,
                ocrStatus: ocrStatus,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int bookId,
                required int sortIndex,
                Value<int?> printedPageNo = const Value.absent(),
                Value<bool> isToc = const Value.absent(),
                Value<bool> pageNoManual = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<String> ocrText = const Value.absent(),
                Value<TidyState?> tidy = const Value.absent(),
                Value<String?> untidiedLines = const Value.absent(),
                Value<String?> ocrLines = const Value.absent(),
                Value<String?> editedText = const Value.absent(),
                Value<OcrStatus> ocrStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => PagesCompanion.insert(
                id: id,
                bookId: bookId,
                sortIndex: sortIndex,
                printedPageNo: printedPageNo,
                isToc: isToc,
                pageNoManual: pageNoManual,
                imagePath: imagePath,
                ocrText: ocrText,
                tidy: tidy,
                untidiedLines: untidiedLines,
                ocrLines: ocrLines,
                editedText: editedText,
                ocrStatus: ocrStatus,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PagesTable, BookPage>(table),
                  $$PagesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                bookId = false,
                bookmarksRefs = false,
                highlightsRefs = false,
                cardsRefs = false,
                pageReadsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (bookmarksRefs) db.bookmarks,
                    if (highlightsRefs) db.highlights,
                    if (cardsRefs) db.cards,
                    if (pageReadsRefs) db.pageReads,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (bookId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.bookId,
                            referencedTable: $$PagesTableReferences
                                ._bookIdTable(db),
                            referencedColumn: $$PagesTableReferences
                                ._bookIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (bookmarksRefs)
                        await $_getPrefetchedDataByColumns<
                          BookPage,
                          $PagesTable,
                          Bookmark,
                          $BookmarksTable
                        >(
                          currentTable: table,
                          referencedTable: $$PagesTableReferences
                              ._bookmarksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PagesTableReferences(
                                db,
                                table,
                                p0,
                              ).bookmarksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                      if (highlightsRefs)
                        await $_getPrefetchedDataByColumns<
                          BookPage,
                          $PagesTable,
                          Highlight,
                          $HighlightsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PagesTableReferences
                              ._highlightsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PagesTableReferences(
                                db,
                                table,
                                p0,
                              ).highlightsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                      if (cardsRefs)
                        await $_getPrefetchedDataByColumns<
                          BookPage,
                          $PagesTable,
                          VocabCard,
                          $CardsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PagesTableReferences
                              ._cardsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PagesTableReferences(db, table, p0).cardsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                      if (pageReadsRefs)
                        await $_getPrefetchedDataByColumns<
                          BookPage,
                          $PagesTable,
                          PageRead,
                          $PageReadsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PagesTableReferences
                              ._pageReadsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PagesTableReferences(
                                db,
                                table,
                                p0,
                              ).pageReadsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'page_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PagesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PagesTable,
      BookPage,
      $$PagesTableFilterComposer,
      $$PagesTableOrderingComposer,
      $$PagesTableAnnotationComposer,
      $$PagesTableCreateCompanionBuilder,
      $$PagesTableUpdateCompanionBuilder,
      (BookPage, $$PagesTableReferences),
      BookPage,
      PrefetchHooks Function({
        bool bookId,
        bool bookmarksRefs,
        bool highlightsRefs,
        bool cardsRefs,
        bool pageReadsRefs,
      })
    >;
typedef $$BookmarksTableCreateCompanionBuilder = BookmarksCompanion Function({
  Value<int> id,
  required int bookId,
  required int pageId,
  Value<String?> note,
  Value<DateTime> createdAt,
});
typedef $$BookmarksTableUpdateCompanionBuilder = BookmarksCompanion Function({
  Value<int> id,
  Value<int> bookId,
  Value<int> pageId,
  Value<String?> note,
  Value<DateTime> createdAt,
});

final class $$BookmarksTableReferences
    extends BaseReferences<_$AppDatabase, $BookmarksTable, Bookmark> {
  $$BookmarksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('bookmarks__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<int>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PagesTable _pageIdTable(_$AppDatabase db) =>
      db.pages.createAlias('bookmarks__page_id__pages__id');

  $$PagesTableProcessedTableManager get pageId {
    final $_column = $_itemColumn<int>('page_id')!;

    final manager = $$PagesTableTableManager(
      $_db,
      $_db.pages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$BookmarksTableFilterComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PagesTableFilterComposer get pageId {
    final $$PagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableFilterComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BookmarksTableOrderingComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PagesTableOrderingComposer get pageId {
    final $$PagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableOrderingComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BookmarksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BookmarksTable> {
  $$BookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PagesTableAnnotationComposer get pageId {
    final $$PagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableAnnotationComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$BookmarksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BookmarksTable,
          Bookmark,
          $$BookmarksTableFilterComposer,
          $$BookmarksTableOrderingComposer,
          $$BookmarksTableAnnotationComposer,
          $$BookmarksTableCreateCompanionBuilder,
          $$BookmarksTableUpdateCompanionBuilder,
          (Bookmark, $$BookmarksTableReferences),
          Bookmark,
          PrefetchHooks Function({bool bookId, bool pageId})
        > {
  $$BookmarksTableTableManager(_$AppDatabase db, $BookmarksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> bookId = const Value.absent(),
                Value<int> pageId = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BookmarksCompanion(
                id: id,
                bookId: bookId,
                pageId: pageId,
                note: note,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int bookId,
                required int pageId,
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BookmarksCompanion.insert(
                id: id,
                bookId: bookId,
                pageId: pageId,
                note: note,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BookmarksTable, Bookmark>(table),
                  $$BookmarksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false, pageId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bookId,
                        referencedTable: $$BookmarksTableReferences
                            ._bookIdTable(db),
                        referencedColumn: $$BookmarksTableReferences
                            ._bookIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (pageId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pageId,
                        referencedTable: $$BookmarksTableReferences
                            ._pageIdTable(db),
                        referencedColumn: $$BookmarksTableReferences
                            ._pageIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$BookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BookmarksTable,
      Bookmark,
      $$BookmarksTableFilterComposer,
      $$BookmarksTableOrderingComposer,
      $$BookmarksTableAnnotationComposer,
      $$BookmarksTableCreateCompanionBuilder,
      $$BookmarksTableUpdateCompanionBuilder,
      (Bookmark, $$BookmarksTableReferences),
      Bookmark,
      PrefetchHooks Function({bool bookId, bool pageId})
    >;
typedef $$HighlightsTableCreateCompanionBuilder = HighlightsCompanion Function({
  Value<int> id,
  required int bookId,
  required int pageId,
  required String content,
  Value<int> start,
  Value<int> color,
  Value<String?> note,
  Value<DateTime> createdAt,
});
typedef $$HighlightsTableUpdateCompanionBuilder = HighlightsCompanion Function({
  Value<int> id,
  Value<int> bookId,
  Value<int> pageId,
  Value<String> content,
  Value<int> start,
  Value<int> color,
  Value<String?> note,
  Value<DateTime> createdAt,
});

final class $$HighlightsTableReferences
    extends BaseReferences<_$AppDatabase, $HighlightsTable, Highlight> {
  $$HighlightsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('highlights__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<int>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PagesTable _pageIdTable(_$AppDatabase db) =>
      db.pages.createAlias('highlights__page_id__pages__id');

  $$PagesTableProcessedTableManager get pageId {
    final $_column = $_itemColumn<int>('page_id')!;

    final manager = $$PagesTableTableManager(
      $_db,
      $_db.pages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$HighlightsTableFilterComposer
    extends Composer<_$AppDatabase, $HighlightsTable> {
  $$HighlightsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get start => $composableBuilder(
    column: $table.start,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PagesTableFilterComposer get pageId {
    final $$PagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableFilterComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$HighlightsTableOrderingComposer
    extends Composer<_$AppDatabase, $HighlightsTable> {
  $$HighlightsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get start => $composableBuilder(
    column: $table.start,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PagesTableOrderingComposer get pageId {
    final $$PagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableOrderingComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$HighlightsTableAnnotationComposer
    extends Composer<_$AppDatabase, $HighlightsTable> {
  $$HighlightsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<int> get start =>
      $composableBuilder(column: $table.start, builder: (column) => column);

  GeneratedColumn<int> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PagesTableAnnotationComposer get pageId {
    final $$PagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableAnnotationComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$HighlightsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HighlightsTable,
          Highlight,
          $$HighlightsTableFilterComposer,
          $$HighlightsTableOrderingComposer,
          $$HighlightsTableAnnotationComposer,
          $$HighlightsTableCreateCompanionBuilder,
          $$HighlightsTableUpdateCompanionBuilder,
          (Highlight, $$HighlightsTableReferences),
          Highlight,
          PrefetchHooks Function({bool bookId, bool pageId})
        > {
  $$HighlightsTableTableManager(_$AppDatabase db, $HighlightsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HighlightsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HighlightsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HighlightsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> bookId = const Value.absent(),
                Value<int> pageId = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<int> start = const Value.absent(),
                Value<int> color = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => HighlightsCompanion(
                id: id,
                bookId: bookId,
                pageId: pageId,
                content: content,
                start: start,
                color: color,
                note: note,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int bookId,
                required int pageId,
                required String content,
                Value<int> start = const Value.absent(),
                Value<int> color = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => HighlightsCompanion.insert(
                id: id,
                bookId: bookId,
                pageId: pageId,
                content: content,
                start: start,
                color: color,
                note: note,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HighlightsTable, Highlight>(table),
                  $$HighlightsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false, pageId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bookId,
                        referencedTable: $$HighlightsTableReferences
                            ._bookIdTable(db),
                        referencedColumn: $$HighlightsTableReferences
                            ._bookIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (pageId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pageId,
                        referencedTable: $$HighlightsTableReferences
                            ._pageIdTable(db),
                        referencedColumn: $$HighlightsTableReferences
                            ._pageIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$HighlightsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HighlightsTable,
      Highlight,
      $$HighlightsTableFilterComposer,
      $$HighlightsTableOrderingComposer,
      $$HighlightsTableAnnotationComposer,
      $$HighlightsTableCreateCompanionBuilder,
      $$HighlightsTableUpdateCompanionBuilder,
      (Highlight, $$HighlightsTableReferences),
      Highlight,
      PrefetchHooks Function({bool bookId, bool pageId})
    >;
typedef $$CardsTableCreateCompanionBuilder = CardsCompanion Function({
  Value<int> id,
  Value<int?> bookId,
  Value<int?> pageId,
  required String surfaceForm,
  required String lemma,
  Value<String> sourceLanguage,
  Value<String> targetLanguage,
  required String meaning,
  Value<String?> contextSentence,
  Value<String?> exampleSource,
  Value<String?> exampleTarget,
  Value<String?> hint,
  Value<String> status,
  Value<double> ease,
  Value<int> interval,
  Value<int> repetitions,
  Value<int> lapses,
  Value<DateTime?> dueAt,
  Value<DateTime?> lastReviewedAt,
  Value<DateTime> createdAt,
});
typedef $$CardsTableUpdateCompanionBuilder = CardsCompanion Function({
  Value<int> id,
  Value<int?> bookId,
  Value<int?> pageId,
  Value<String> surfaceForm,
  Value<String> lemma,
  Value<String> sourceLanguage,
  Value<String> targetLanguage,
  Value<String> meaning,
  Value<String?> contextSentence,
  Value<String?> exampleSource,
  Value<String?> exampleTarget,
  Value<String?> hint,
  Value<String> status,
  Value<double> ease,
  Value<int> interval,
  Value<int> repetitions,
  Value<int> lapses,
  Value<DateTime?> dueAt,
  Value<DateTime?> lastReviewedAt,
  Value<DateTime> createdAt,
});

final class $$CardsTableReferences
    extends BaseReferences<_$AppDatabase, $CardsTable, VocabCard> {
  $$CardsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('cards__book_id__books__id');

  $$BooksTableProcessedTableManager? get bookId {
    final $_column = $_itemColumn<int>('book_id');
    if ($_column == null) return null;
    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PagesTable _pageIdTable(_$AppDatabase db) =>
      db.pages.createAlias('cards__page_id__pages__id');

  $$PagesTableProcessedTableManager? get pageId {
    final $_column = $_itemColumn<int>('page_id');
    if ($_column == null) return null;
    final manager = $$PagesTableTableManager(
      $_db,
      $_db.pages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CardsTableFilterComposer extends Composer<_$AppDatabase, $CardsTable> {
  $$CardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get surfaceForm => $composableBuilder(
    column: $table.surfaceForm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lemma => $composableBuilder(
    column: $table.lemma,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceLanguage => $composableBuilder(
    column: $table.sourceLanguage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetLanguage => $composableBuilder(
    column: $table.targetLanguage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get meaning => $composableBuilder(
    column: $table.meaning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contextSentence => $composableBuilder(
    column: $table.contextSentence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exampleSource => $composableBuilder(
    column: $table.exampleSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exampleTarget => $composableBuilder(
    column: $table.exampleTarget,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hint => $composableBuilder(
    column: $table.hint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get ease => $composableBuilder(
    column: $table.ease,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get interval => $composableBuilder(
    column: $table.interval,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get repetitions => $composableBuilder(
    column: $table.repetitions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lapses => $composableBuilder(
    column: $table.lapses,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastReviewedAt => $composableBuilder(
    column: $table.lastReviewedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PagesTableFilterComposer get pageId {
    final $$PagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableFilterComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardsTableOrderingComposer
    extends Composer<_$AppDatabase, $CardsTable> {
  $$CardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get surfaceForm => $composableBuilder(
    column: $table.surfaceForm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lemma => $composableBuilder(
    column: $table.lemma,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceLanguage => $composableBuilder(
    column: $table.sourceLanguage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetLanguage => $composableBuilder(
    column: $table.targetLanguage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get meaning => $composableBuilder(
    column: $table.meaning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contextSentence => $composableBuilder(
    column: $table.contextSentence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exampleSource => $composableBuilder(
    column: $table.exampleSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exampleTarget => $composableBuilder(
    column: $table.exampleTarget,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hint => $composableBuilder(
    column: $table.hint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get ease => $composableBuilder(
    column: $table.ease,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get interval => $composableBuilder(
    column: $table.interval,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get repetitions => $composableBuilder(
    column: $table.repetitions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lapses => $composableBuilder(
    column: $table.lapses,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastReviewedAt => $composableBuilder(
    column: $table.lastReviewedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PagesTableOrderingComposer get pageId {
    final $$PagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableOrderingComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CardsTable> {
  $$CardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get surfaceForm => $composableBuilder(
    column: $table.surfaceForm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lemma =>
      $composableBuilder(column: $table.lemma, builder: (column) => column);

  GeneratedColumn<String> get sourceLanguage => $composableBuilder(
    column: $table.sourceLanguage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetLanguage => $composableBuilder(
    column: $table.targetLanguage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get meaning =>
      $composableBuilder(column: $table.meaning, builder: (column) => column);

  GeneratedColumn<String> get contextSentence => $composableBuilder(
    column: $table.contextSentence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get exampleSource => $composableBuilder(
    column: $table.exampleSource,
    builder: (column) => column,
  );

  GeneratedColumn<String> get exampleTarget => $composableBuilder(
    column: $table.exampleTarget,
    builder: (column) => column,
  );

  GeneratedColumn<String> get hint =>
      $composableBuilder(column: $table.hint, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<double> get ease =>
      $composableBuilder(column: $table.ease, builder: (column) => column);

  GeneratedColumn<int> get interval =>
      $composableBuilder(column: $table.interval, builder: (column) => column);

  GeneratedColumn<int> get repetitions => $composableBuilder(
    column: $table.repetitions,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lapses =>
      $composableBuilder(column: $table.lapses, builder: (column) => column);

  GeneratedColumn<DateTime> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastReviewedAt => $composableBuilder(
    column: $table.lastReviewedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PagesTableAnnotationComposer get pageId {
    final $$PagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableAnnotationComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CardsTable,
          VocabCard,
          $$CardsTableFilterComposer,
          $$CardsTableOrderingComposer,
          $$CardsTableAnnotationComposer,
          $$CardsTableCreateCompanionBuilder,
          $$CardsTableUpdateCompanionBuilder,
          (VocabCard, $$CardsTableReferences),
          VocabCard,
          PrefetchHooks Function({bool bookId, bool pageId})
        > {
  $$CardsTableTableManager(_$AppDatabase db, $CardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> bookId = const Value.absent(),
                Value<int?> pageId = const Value.absent(),
                Value<String> surfaceForm = const Value.absent(),
                Value<String> lemma = const Value.absent(),
                Value<String> sourceLanguage = const Value.absent(),
                Value<String> targetLanguage = const Value.absent(),
                Value<String> meaning = const Value.absent(),
                Value<String?> contextSentence = const Value.absent(),
                Value<String?> exampleSource = const Value.absent(),
                Value<String?> exampleTarget = const Value.absent(),
                Value<String?> hint = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<double> ease = const Value.absent(),
                Value<int> interval = const Value.absent(),
                Value<int> repetitions = const Value.absent(),
                Value<int> lapses = const Value.absent(),
                Value<DateTime?> dueAt = const Value.absent(),
                Value<DateTime?> lastReviewedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CardsCompanion(
                id: id,
                bookId: bookId,
                pageId: pageId,
                surfaceForm: surfaceForm,
                lemma: lemma,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage,
                meaning: meaning,
                contextSentence: contextSentence,
                exampleSource: exampleSource,
                exampleTarget: exampleTarget,
                hint: hint,
                status: status,
                ease: ease,
                interval: interval,
                repetitions: repetitions,
                lapses: lapses,
                dueAt: dueAt,
                lastReviewedAt: lastReviewedAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> bookId = const Value.absent(),
                Value<int?> pageId = const Value.absent(),
                required String surfaceForm,
                required String lemma,
                Value<String> sourceLanguage = const Value.absent(),
                Value<String> targetLanguage = const Value.absent(),
                required String meaning,
                Value<String?> contextSentence = const Value.absent(),
                Value<String?> exampleSource = const Value.absent(),
                Value<String?> exampleTarget = const Value.absent(),
                Value<String?> hint = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<double> ease = const Value.absent(),
                Value<int> interval = const Value.absent(),
                Value<int> repetitions = const Value.absent(),
                Value<int> lapses = const Value.absent(),
                Value<DateTime?> dueAt = const Value.absent(),
                Value<DateTime?> lastReviewedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => CardsCompanion.insert(
                id: id,
                bookId: bookId,
                pageId: pageId,
                surfaceForm: surfaceForm,
                lemma: lemma,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage,
                meaning: meaning,
                contextSentence: contextSentence,
                exampleSource: exampleSource,
                exampleTarget: exampleTarget,
                hint: hint,
                status: status,
                ease: ease,
                interval: interval,
                repetitions: repetitions,
                lapses: lapses,
                dueAt: dueAt,
                lastReviewedAt: lastReviewedAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CardsTable, VocabCard>(table),
                  $$CardsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false, pageId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bookId,
                        referencedTable: $$CardsTableReferences._bookIdTable(
                          db,
                        ),
                        referencedColumn: $$CardsTableReferences
                            ._bookIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (pageId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pageId,
                        referencedTable: $$CardsTableReferences._pageIdTable(
                          db,
                        ),
                        referencedColumn: $$CardsTableReferences
                            ._pageIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CardsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CardsTable,
      VocabCard,
      $$CardsTableFilterComposer,
      $$CardsTableOrderingComposer,
      $$CardsTableAnnotationComposer,
      $$CardsTableCreateCompanionBuilder,
      $$CardsTableUpdateCompanionBuilder,
      (VocabCard, $$CardsTableReferences),
      VocabCard,
      PrefetchHooks Function({bool bookId, bool pageId})
    >;
typedef $$UserWordsTableCreateCompanionBuilder = UserWordsCompanion Function({
  Value<int> id,
  required String word,
  Value<String> sourceLanguage,
  Value<String> targetLanguage,
  required String meaning,
  Value<DateTime> createdAt,
});
typedef $$UserWordsTableUpdateCompanionBuilder = UserWordsCompanion Function({
  Value<int> id,
  Value<String> word,
  Value<String> sourceLanguage,
  Value<String> targetLanguage,
  Value<String> meaning,
  Value<DateTime> createdAt,
});

class $$UserWordsTableFilterComposer
    extends Composer<_$AppDatabase, $UserWordsTable> {
  $$UserWordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get word => $composableBuilder(
    column: $table.word,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceLanguage => $composableBuilder(
    column: $table.sourceLanguage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetLanguage => $composableBuilder(
    column: $table.targetLanguage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get meaning => $composableBuilder(
    column: $table.meaning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserWordsTableOrderingComposer
    extends Composer<_$AppDatabase, $UserWordsTable> {
  $$UserWordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get word => $composableBuilder(
    column: $table.word,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceLanguage => $composableBuilder(
    column: $table.sourceLanguage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetLanguage => $composableBuilder(
    column: $table.targetLanguage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get meaning => $composableBuilder(
    column: $table.meaning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserWordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserWordsTable> {
  $$UserWordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get word =>
      $composableBuilder(column: $table.word, builder: (column) => column);

  GeneratedColumn<String> get sourceLanguage => $composableBuilder(
    column: $table.sourceLanguage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetLanguage => $composableBuilder(
    column: $table.targetLanguage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get meaning =>
      $composableBuilder(column: $table.meaning, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$UserWordsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserWordsTable,
          UserWord,
          $$UserWordsTableFilterComposer,
          $$UserWordsTableOrderingComposer,
          $$UserWordsTableAnnotationComposer,
          $$UserWordsTableCreateCompanionBuilder,
          $$UserWordsTableUpdateCompanionBuilder,
          (UserWord, BaseReferences<_$AppDatabase, $UserWordsTable, UserWord>),
          UserWord,
          PrefetchHooks Function()
        > {
  $$UserWordsTableTableManager(_$AppDatabase db, $UserWordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserWordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserWordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserWordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> word = const Value.absent(),
                Value<String> sourceLanguage = const Value.absent(),
                Value<String> targetLanguage = const Value.absent(),
                Value<String> meaning = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => UserWordsCompanion(
                id: id,
                word: word,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage,
                meaning: meaning,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String word,
                Value<String> sourceLanguage = const Value.absent(),
                Value<String> targetLanguage = const Value.absent(),
                required String meaning,
                Value<DateTime> createdAt = const Value.absent(),
              }) => UserWordsCompanion.insert(
                id: id,
                word: word,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage,
                meaning: meaning,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserWordsTable, UserWord>(table),
                  BaseReferences<_$AppDatabase, $UserWordsTable, UserWord>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserWordsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserWordsTable,
      UserWord,
      $$UserWordsTableFilterComposer,
      $$UserWordsTableOrderingComposer,
      $$UserWordsTableAnnotationComposer,
      $$UserWordsTableCreateCompanionBuilder,
      $$UserWordsTableUpdateCompanionBuilder,
      (UserWord, BaseReferences<_$AppDatabase, $UserWordsTable, UserWord>),
      UserWord,
      PrefetchHooks Function()
    >;
typedef $$ActivityTableCreateCompanionBuilder = ActivityCompanion Function({
  required String day,
  Value<int> readSeconds,
  Value<int> cardsReviewed,
  Value<int> rowid,
});
typedef $$ActivityTableUpdateCompanionBuilder = ActivityCompanion Function({
  Value<String> day,
  Value<int> readSeconds,
  Value<int> cardsReviewed,
  Value<int> rowid,
});

class $$ActivityTableFilterComposer
    extends Composer<_$AppDatabase, $ActivityTable> {
  $$ActivityTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get readSeconds => $composableBuilder(
    column: $table.readSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cardsReviewed => $composableBuilder(
    column: $table.cardsReviewed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ActivityTableOrderingComposer
    extends Composer<_$AppDatabase, $ActivityTable> {
  $$ActivityTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get readSeconds => $composableBuilder(
    column: $table.readSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cardsReviewed => $composableBuilder(
    column: $table.cardsReviewed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ActivityTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActivityTable> {
  $$ActivityTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get readSeconds => $composableBuilder(
    column: $table.readSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<int> get cardsReviewed => $composableBuilder(
    column: $table.cardsReviewed,
    builder: (column) => column,
  );
}

class $$ActivityTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ActivityTable,
          ActivityDay,
          $$ActivityTableFilterComposer,
          $$ActivityTableOrderingComposer,
          $$ActivityTableAnnotationComposer,
          $$ActivityTableCreateCompanionBuilder,
          $$ActivityTableUpdateCompanionBuilder,
          (
            ActivityDay,
            BaseReferences<_$AppDatabase, $ActivityTable, ActivityDay>,
          ),
          ActivityDay,
          PrefetchHooks Function()
        > {
  $$ActivityTableTableManager(_$AppDatabase db, $ActivityTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActivityTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActivityTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActivityTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> day = const Value.absent(),
                Value<int> readSeconds = const Value.absent(),
                Value<int> cardsReviewed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActivityCompanion(
                day: day,
                readSeconds: readSeconds,
                cardsReviewed: cardsReviewed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String day,
                Value<int> readSeconds = const Value.absent(),
                Value<int> cardsReviewed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActivityCompanion.insert(
                day: day,
                readSeconds: readSeconds,
                cardsReviewed: cardsReviewed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActivityTable, ActivityDay>(table),
                  BaseReferences<_$AppDatabase, $ActivityTable, ActivityDay>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ActivityTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ActivityTable,
      ActivityDay,
      $$ActivityTableFilterComposer,
      $$ActivityTableOrderingComposer,
      $$ActivityTableAnnotationComposer,
      $$ActivityTableCreateCompanionBuilder,
      $$ActivityTableUpdateCompanionBuilder,
      (ActivityDay, BaseReferences<_$AppDatabase, $ActivityTable, ActivityDay>),
      ActivityDay,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          Setting,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (Setting, BaseReferences<_$AppDatabase, $SettingsTable, Setting>),
          Setting,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, Setting>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, Setting>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      Setting,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (Setting, BaseReferences<_$AppDatabase, $SettingsTable, Setting>),
      Setting,
      PrefetchHooks Function()
    >;
typedef $$PageReadsTableCreateCompanionBuilder = PageReadsCompanion Function({
  Value<int> pageId,
  required int bookId,
  Value<int> seconds,
  Value<DateTime?> readAt,
});
typedef $$PageReadsTableUpdateCompanionBuilder = PageReadsCompanion Function({
  Value<int> pageId,
  Value<int> bookId,
  Value<int> seconds,
  Value<DateTime?> readAt,
});

final class $$PageReadsTableReferences
    extends BaseReferences<_$AppDatabase, $PageReadsTable, PageRead> {
  $$PageReadsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PagesTable _pageIdTable(_$AppDatabase db) =>
      db.pages.createAlias('page_reads__page_id__pages__id');

  $$PagesTableProcessedTableManager get pageId {
    final $_column = $_itemColumn<int>('page_id')!;

    final manager = $$PagesTableTableManager(
      $_db,
      $_db.pages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('page_reads__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<int>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PageReadsTableFilterComposer
    extends Composer<_$AppDatabase, $PageReadsTable> {
  $$PageReadsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seconds => $composableBuilder(
    column: $table.seconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnFilters(column),
  );

  $$PagesTableFilterComposer get pageId {
    final $$PagesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableFilterComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageReadsTableOrderingComposer
    extends Composer<_$AppDatabase, $PageReadsTable> {
  $$PageReadsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seconds => $composableBuilder(
    column: $table.seconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$PagesTableOrderingComposer get pageId {
    final $$PagesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableOrderingComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageReadsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PageReadsTable> {
  $$PageReadsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seconds =>
      $composableBuilder(column: $table.seconds, builder: (column) => column);

  GeneratedColumn<DateTime> get readAt =>
      $composableBuilder(column: $table.readAt, builder: (column) => column);

  $$PagesTableAnnotationComposer get pageId {
    final $$PagesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pageId,
      referencedTable: $db.pages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PagesTableAnnotationComposer(
            $db: $db,
            $table: $db.pages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PageReadsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PageReadsTable,
          PageRead,
          $$PageReadsTableFilterComposer,
          $$PageReadsTableOrderingComposer,
          $$PageReadsTableAnnotationComposer,
          $$PageReadsTableCreateCompanionBuilder,
          $$PageReadsTableUpdateCompanionBuilder,
          (PageRead, $$PageReadsTableReferences),
          PageRead,
          PrefetchHooks Function({bool pageId, bool bookId})
        > {
  $$PageReadsTableTableManager(_$AppDatabase db, $PageReadsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PageReadsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PageReadsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PageReadsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> pageId = const Value.absent(),
                Value<int> bookId = const Value.absent(),
                Value<int> seconds = const Value.absent(),
                Value<DateTime?> readAt = const Value.absent(),
              }) => PageReadsCompanion(
                pageId: pageId,
                bookId: bookId,
                seconds: seconds,
                readAt: readAt,
              ),
          createCompanionCallback:
              ({
                Value<int> pageId = const Value.absent(),
                required int bookId,
                Value<int> seconds = const Value.absent(),
                Value<DateTime?> readAt = const Value.absent(),
              }) => PageReadsCompanion.insert(
                pageId: pageId,
                bookId: bookId,
                seconds: seconds,
                readAt: readAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PageReadsTable, PageRead>(table),
                  $$PageReadsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({pageId = false, bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (pageId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pageId,
                        referencedTable: $$PageReadsTableReferences
                            ._pageIdTable(db),
                        referencedColumn: $$PageReadsTableReferences
                            ._pageIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (bookId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bookId,
                        referencedTable: $$PageReadsTableReferences
                            ._bookIdTable(db),
                        referencedColumn: $$PageReadsTableReferences
                            ._bookIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PageReadsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PageReadsTable,
      PageRead,
      $$PageReadsTableFilterComposer,
      $$PageReadsTableOrderingComposer,
      $$PageReadsTableAnnotationComposer,
      $$PageReadsTableCreateCompanionBuilder,
      $$PageReadsTableUpdateCompanionBuilder,
      (PageRead, $$PageReadsTableReferences),
      PageRead,
      PrefetchHooks Function({bool pageId, bool bookId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db, _db.books);
  $$PagesTableTableManager get pages =>
      $$PagesTableTableManager(_db, _db.pages);
  $$BookmarksTableTableManager get bookmarks =>
      $$BookmarksTableTableManager(_db, _db.bookmarks);
  $$HighlightsTableTableManager get highlights =>
      $$HighlightsTableTableManager(_db, _db.highlights);
  $$CardsTableTableManager get cards =>
      $$CardsTableTableManager(_db, _db.cards);
  $$UserWordsTableTableManager get userWords =>
      $$UserWordsTableTableManager(_db, _db.userWords);
  $$ActivityTableTableManager get activity =>
      $$ActivityTableTableManager(_db, _db.activity);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
  $$PageReadsTableTableManager get pageReads =>
      $$PageReadsTableTableManager(_db, _db.pageReads);
}
