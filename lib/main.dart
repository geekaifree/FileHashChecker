import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';

void main() => runApp(const MaterialApp(
  debugShowCheckedModeBanner: false,
  title: '文件哈希校验',
  home: FileHashCheckerApp(),
));

class FileHashCheckerApp extends StatefulWidget {
  const FileHashCheckerApp({super.key});
  @override
  State<FileHashCheckerApp> createState() => _FileHashCheckerAppState();
}

class _FileHashCheckerAppState extends State<FileHashCheckerApp> {
  String _filePath = '';
  String _fileName = '';
  int _fileSize = 0;
  String _md5 = '';
  String _sha1 = '';
  String _sha256 = '';
  bool _calculating = false;
  String _comparePath = '';
  String _compareSha256 = '';
  String _compareResult = '';

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.isEmpty) return;
    final path = result.files.first.path!;
    final file = File(path);
    setState(() {
      _filePath = path;
      _fileName = path.split('/').last;
      _fileSize = file.lengthSync();
      _md5 = '';
      _sha1 = '';
      _sha256 = '';
      _compareResult = '';
    });
    _calculateHashes(path);
  }

  Future<void> _calculateHashes(String path) async {
    setState(() => _calculating = true);
    final results = await Future.wait([
      Process.run('md5', ['-q', path]),
      Process.run('shasum', ['-a', '1', path]),
      Process.run('shasum', ['-a', '256', path]),
    ]);
    setState(() {
      _md5 = (results[0].exitCode == 0) ? results[0].stdout.toString().trim() : '计算失败';
      _sha1 = (results[1].exitCode == 0) ? results[1].stdout.toString().split(' ').first.trim() : '计算失败';
      _sha256 = (results[2].exitCode == 0) ? results[2].stdout.toString().split(' ').first.trim() : '计算失败';
      _calculating = false;
    });
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: const Text('已复制到剪贴板'), backgroundColor: const Color(0xFF4CAF50), duration: const Duration(seconds: 1)),
    );
  }

  Future<void> _compareFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.isEmpty) return;
    final path = result.files.first.path!;
    final r = await Process.run('shasum', ['-a', '256', path]);
    final hash = r.exitCode == 0 ? r.stdout.toString().split(' ').first.trim() : '';
    setState(() {
      _comparePath = path.split('/').last;
      _compareSha256 = hash;
      _compareResult = hash.isEmpty ? '计算失败' : (hash == _sha256 ? '✅ 文件一致' : '❌ 文件不同');
    });
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
    return '${(bytes / 1024 / 1024 / 1024).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('文件哈希校验'),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.upload_file), onPressed: _pickFile, tooltip: '选择文件'),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // File info card
            if (_filePath.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.insert_drive_file, color: Color(0xFF4CAF50), size: 28),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_fileName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text('$_filePath\n${_formatSize(_fileSize)}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ])),
                ]),
              ],
            ))),
            const SizedBox(height: 12),
            // Hash results
            if (_calculating) const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: Color(0xFF4CAF50)))),
            if (_md5.isNotEmpty) ...[
              _hashCard('MD5', _md5, const Color(0xFF2196F3)),
              const SizedBox(height: 8),
              _hashCard('SHA-1', _sha1, const Color(0xFFFF9800)),
              const SizedBox(height: 8),
              _hashCard('SHA-256', _sha256, const Color(0xFF4CAF50)),
            ],
            if (_filePath.isEmpty) Center(child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: Column(children: [
                Icon(Icons.upload_file, size: 64, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text('点击选择文件', style: TextStyle(fontSize: 16, color: Colors.grey[400])),
                const SizedBox(height: 8),
                ElevatedButton.icon(onPressed: _pickFile, icon: const Icon(Icons.folder_open), label: const Text('选择文件'),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4CAF50), foregroundColor: Colors.white)),
              ]),
            )),
            // Compare section
            if (_sha256.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('文件对比', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 8),
                  const Text('选择另一个文件，自动对比 SHA-256 是否一致', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 12),
                  SizedBox(width: double.infinity, child: OutlinedButton.icon(
                    onPressed: _compareFile,
                    icon: const Icon(Icons.compare_arrows),
                    label: const Text('选择文件进行对比'),
                  )),
                  if (_compareResult.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _compareResult.contains('✅') ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_compareResult, style: TextStyle(fontWeight: FontWeight.bold,
                          color: _compareResult.contains('✅') ? const Color(0xFF2E7D32) : const Color(0xFFC62828), fontSize: 14)),
                        if (_comparePath.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text('对比文件: $_comparePath', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                        ],
                      ]),
                    ),
                  ],
                ],
              ))),
            ],
          ],
        ),
      ),
    );
  }

  Widget _hashCard(String label, String hash, Color color) {
    return Card(child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
      Container(width: 4, height: 40, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontWeight: FontWeight.w600, color: color, fontSize: 12)),
        const SizedBox(height: 2),
        SelectableText(hash, style: const TextStyle(fontFamily: 'monospace', fontSize: 13)),
      ])),
      IconButton(icon: const Icon(Icons.copy, size: 18), onPressed: () => _copyToClipboard(hash), tooltip: '复制'),
    ])));
  }
}
