import 'dart:convert';
import 'dart:typed_data';

/// 无第三方依赖的最小 XLSX 生成器（ZIP store + inlineStr）。
class MiniXlsx {
  static String colName(int index) {
    var n = index + 1;
    var s = '';
    while (n > 0) {
      final rem = (n - 1) % 26;
      s = String.fromCharCode(65 + rem) + s;
      n = (n - 1) ~/ 26;
    }
    return s;
  }

  static String escapeXml(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static List<int> build(List<List<Object?>> rows, {String sheetName = '排课记录'}) {
    final sheetBuf = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..write('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">')
      ..write('<sheetData>');
    for (var r = 0; r < rows.length; r++) {
      sheetBuf.write('<row r="${r + 1}">');
      final row = rows[r];
      for (var c = 0; c < row.length; c++) {
        final value = row[c]?.toString() ?? '';
        final ref = '${colName(c)}${r + 1}';
        sheetBuf.write('<c r="$ref" t="inlineStr"><is><t xml:space="preserve">');
        sheetBuf.write(escapeXml(value));
        sheetBuf.write('</t></is></c>');
      }
      sheetBuf.write('</row>');
    }
    sheetBuf.write('</sheetData></worksheet>');

    const types = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
</Types>''';

    const rootRels = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>''';

    final workbook = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
<sheets><sheet name="${escapeXml(sheetName)}" sheetId="1" r:id="rId1"/></sheets>
</workbook>''';

    const workbookRels = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''';

    const styles = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
<fonts count="1"><font><sz val="11"/><name val="Calibri"/></font></fonts>
<fills count="1"><fill><patternFill patternType="none"/></fill></fills>
<borders count="1"><border/></borders>
<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
<cellXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/></cellXfs>
</styleSheet>''';

    return zip({
      '[Content_Types].xml': utf8.encode(types),
      '_rels/.rels': utf8.encode(rootRels),
      'xl/workbook.xml': utf8.encode(workbook),
      'xl/_rels/workbook.xml.rels': utf8.encode(workbookRels),
      'xl/styles.xml': utf8.encode(styles),
      'xl/worksheets/sheet1.xml': utf8.encode(sheetBuf.toString()),
    });
  }

  static int _crc32(List<int> data) {
    var crc = 0xFFFFFFFF;
    for (final b in data) {
      crc ^= b;
      for (var k = 0; k < 8; k++) {
        crc = (crc >> 1) ^ (0xEDB88320 & (-(crc & 1)));
      }
    }
    return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }

  static void _u16(ByteData bd, int offset, int value) =>
      bd.setUint16(offset, value, Endian.little);
  static void _u32(ByteData bd, int offset, int value) =>
      bd.setUint32(offset, value, Endian.little);

  static List<int> zip(Map<String, List<int>> files) {
    final names = files.keys.toList();
    final local = BytesBuilder();
    final central = BytesBuilder();
    final offsets = <String, int>{};

    for (final name in names) {
      final nameBytes = utf8.encode(name);
      final content = files[name]!;
      final crc = _crc32(content);
      offsets[name] = local.length;

      final lh = ByteData(30);
      _u32(lh, 0, 0x04034B50);
      _u16(lh, 4, 20);
      _u16(lh, 6, 0x0800);
      _u16(lh, 8, 0);
      _u16(lh, 10, 0);
      _u16(lh, 12, 0);
      _u32(lh, 14, crc);
      _u32(lh, 18, content.length);
      _u32(lh, 22, content.length);
      _u16(lh, 26, nameBytes.length);
      _u16(lh, 28, 0);
      local
        ..add(lh.buffer.asUint8List())
        ..add(nameBytes)
        ..add(content);

      final ch = ByteData(46);
      _u32(ch, 0, 0x02014B50);
      _u16(ch, 4, 20);
      _u16(ch, 6, 20);
      _u16(ch, 8, 0x0800);
      _u16(ch, 10, 0);
      _u16(ch, 12, 0);
      _u16(ch, 14, 0);
      _u32(ch, 16, crc);
      _u32(ch, 20, content.length);
      _u32(ch, 24, content.length);
      _u16(ch, 28, nameBytes.length);
      _u16(ch, 30, 0);
      _u16(ch, 32, 0);
      _u16(ch, 34, 0);
      _u16(ch, 36, 0);
      _u32(ch, 38, 0);
      _u32(ch, 42, offsets[name]!);
      central
        ..add(ch.buffer.asUint8List())
        ..add(nameBytes);
    }

    final localBytes = local.takeBytes();
    final centralBytes = central.takeBytes();
    final eocd = ByteData(22);
    _u32(eocd, 0, 0x06054B50);
    _u16(eocd, 4, 0);
    _u16(eocd, 6, 0);
    _u16(eocd, 8, names.length);
    _u16(eocd, 10, names.length);
    _u32(eocd, 12, centralBytes.length);
    _u32(eocd, 16, localBytes.length);
    _u16(eocd, 20, 0);

    return [
      ...localBytes,
      ...centralBytes,
      ...eocd.buffer.asUint8List(),
    ];
  }
}
