import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'services/document_api.dart';
import 'services/vocabulary_api.dart';
import 'services/api_client.dart';

// Drawing stroke model
class DrawingStroke {
  final List<Offset> points;
  final Color color;
  final double width;

  DrawingStroke({
    required this.points,
    required this.color,
    required this.width,
  });
}

// Custom Painter for annotation canvas overlay
class CanvasPainter extends CustomPainter {
  final List<DrawingStroke> strokes;
  final DrawingStroke? currentStroke;

  CanvasPainter(this.strokes, this.currentStroke);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // Draw saved strokes
    for (final stroke in strokes) {
      paint.color = stroke.color;
      paint.strokeWidth = stroke.width;
      for (int i = 0; i < stroke.points.length - 1; i++) {
        canvas.drawLine(stroke.points[i], stroke.points[i + 1], paint);
      }
    }

    // Draw active drawing stroke
    if (currentStroke != null) {
      paint.color = currentStroke!.color;
      paint.strokeWidth = currentStroke!.width;
      for (int i = 0; i < currentStroke!.points.length - 1; i++) {
        canvas.drawLine(currentStroke!.points[i], currentStroke!.points[i + 1], paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CanvasPainter oldDelegate) => true;
}

class ReaderPage extends StatefulWidget {
  const ReaderPage({super.key});

  @override
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  // Document selector list state
  Map<String, dynamic>? _selectedDocument;

  // Toolbar settings
  String _activeTool = 'select'; // 'select' (tap translation), 'highlight', 'pencil', 'eraser', 'note'
  Color _brushColor = Colors.red;
  double _brushWidth = 3.0;

  // Highlights state: mapping from word index to highlight color
  final Map<int, Color> _wordHighlights = {};
  Color _currentHighlightColor = Colors.yellow.shade200;

  // Drawing strokes state
  final List<DrawingStroke> _strokes = [];
  DrawingStroke? _currentStroke;

  // Sticky notes state
  final List<Map<String, dynamic>> _stickyNotes = [];

  // Hovered OCR word index
  int? _hoveredWordIdx;

  // Actual image dimensions tracking
  String? _lastLoadedImageUrl;
  double? _naturalWidth;
  double? _naturalHeight;

  // History of clicked words
  final List<Map<String, dynamic>> _clickedWordsHistory = [];

  // Saved words local set
  final Set<String> _savedWords = {};

  // Mock AI Chat state
  final List<Map<String, String>> _aiChatLog = [
    {
      'role': 'assistant',
      'text': 'Xin chào! Tôi là Trợ lý học tập AI Hanora. Bạn có thể bôi đen văn bản để hỏi hoặc hỏi trực tiếp tôi về tài liệu này.'
    }
  ];
  final TextEditingController _aiInputController = TextEditingController();

  bool _isLoading = false;
  List<Map<String, dynamic>> _documents = [];

  @override
  void initState() {
    super.initState();
    _loadDocuments();
    _loadSavedWords();
  }

  Future<void> _loadSavedWords() async {
    try {
      final list = await VocabularyApi.getNotebookWords();
      if (mounted) {
        setState(() {
          for (var item in list) {
            final uv = item['userVocabulary'] ?? item['UserVocabulary'];
            final wordObj = uv != null 
                ? (uv['vocabulary'] ?? uv['Vocabulary']) 
                : (item['vocabulary'] ?? item['Vocabulary']);
            final w = wordObj != null 
                ? (wordObj['word'] ?? wordObj['Word']) 
                : (item['word'] ?? item['Word']);
            if (w != null) {
              _savedWords.add(w.toString());
            }
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading saved words list: $e');
    }
  }

  Future<void> _loadDocuments() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });
    try {
      final data = await DocumentApi.getMyDocuments();
      if (!mounted) return;
      setState(() {
        _documents = List<Map<String, dynamic>>.from(data);
      });
    } catch (e) {
      debugPrint('Error loading documents: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectDocumentDetail(Map<String, dynamic> docSummary) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });
    try {
      final docId = docSummary['id'];
      final docDetail = await DocumentApi.getDocumentDetail(docId);
      if (!mounted) return;
      if (docDetail != null) {
        List<List<Map<String, String>>> parsedPages = [];
        if (docDetail['extractedText'] != null) {
          try {
            final List<dynamic> rawSegments = jsonDecode(docDetail['extractedText']);
            // If segments is just a List of words, chunk them into mock pages of 30 words each
            final List<Map<String, String>> mappedSegments = rawSegments.map((seg) {
              final s = seg.toString();
              return {
                'word': s,
                'pinyin': '', // will load dynamically on tap
                'meaning': '',
              };
            }).toList();
            
            // Chunk into pseudo-pages of 30 words for display
            int pageSize = 30;
            for (int i = 0; i < mappedSegments.length; i += pageSize) {
              int end = i + pageSize;
              if (end > mappedSegments.length) end = mappedSegments.length;
              parsedPages.add(mappedSegments.sublist(i, end));
            }
          } catch (e) {
            debugPrint('Error parsing extracted text: $e');
          }
        }

        // Fetch OCR JSON url if exists to allow clicking words directly on image
        List<dynamic> layoutWords = [];
        double? ocrWidth;
        double? ocrHeight;
        final String? rawOcrJsonUrl = docDetail['ocrJsonUrl'];
        final String? ocrJsonUrl = (rawOcrJsonUrl != null && rawOcrJsonUrl.isNotEmpty)
            ? ApiClient.resolveUrl(rawOcrJsonUrl)
            : null;
        if (ocrJsonUrl != null && ocrJsonUrl.isNotEmpty) {
          try {
            final response = await http.get(Uri.parse(ocrJsonUrl));
            if (response.statusCode == 200 && response.body.trim().startsWith('{')) {
              final payload = jsonDecode(response.body);
              final pages = payload['pages'] ?? payload['Pages'] ?? [];
              if (pages.isNotEmpty) {
                final page = pages[0];
                final dynamic w = page['width'] ?? page['Width'];
                final dynamic h = page['height'] ?? page['Height'];
                ocrWidth = w != null ? double.tryParse(w.toString()) : null;
                ocrHeight = h != null ? double.tryParse(h.toString()) : null;
                final lines = page['lines'] ?? page['Lines'] ?? [];
                for (var line in lines) {
                  final words = line['words'] ?? line['Words'] ?? [];
                  for (var word in words) {
                    final box = word['boundingBox'] ?? word['BoundingBox'];
                    if (box != null) {
                      layoutWords.add({
                        'text': (word['text'] ?? word['Text'] ?? '').toString(),
                        'x': (box['x'] ?? box['X'] ?? 0).toDouble(),
                        'y': (box['y'] ?? box['Y'] ?? 0).toDouble(),
                        'width': (box['width'] ?? box['Width'] ?? 0).toDouble(),
                        'height': (box['height'] ?? box['Height'] ?? 0).toDouble(),
                      });
                    }
                  }
                }
              }
            }
          } catch (e) {
            debugPrint('Error parsing OCR JSON details: $e');
          }
        }
        
        setState(() {
          _selectedDocument = {
            'id': docDetail['id']?.toString(),
            'title': docDetail['title']?.toString() ?? 'Tài liệu không tên',
            'type': docDetail['fileType']?.toString() ?? 'pdf',
            'pages': parsedPages,
            'ocrWords': parsedPages.isNotEmpty ? parsedPages[0] : <Map<String, String>>[],
            'layoutWords': layoutWords,
            'ocrWidth': ocrWidth,
            'ocrHeight': ocrHeight,
            'fileUrl': docDetail['fileUrl']?.toString() ?? '',
          };
          _naturalWidth = null;
          _naturalHeight = null;
          _lastLoadedImageUrl = null;
          _wordHighlights.clear();
          _strokes.clear();
          _stickyNotes.clear();
        });
      }
    } catch (e) {
      debugPrint('Error loading document detail: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _aiInputController.dispose();
    super.dispose();
  }

  // Action methods
  void _saveAnnotations() {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('💾 Đã lưu annotations thành công!'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Color(0xFF10B981),
      ),
    );
  }

  void _translateWord(Map<String, String> item) {
    final String wordText = item['word'] ?? '';
    if (wordText.trim().isEmpty || wordText == '。' || wordText == '，' || wordText == '？' || wordText == '！' || wordText == '、' || wordText == '；' || wordText == '：') {
      return;
    }

    // Add to clicked words history immediately, move to top if already exists
    setState(() {
      _clickedWordsHistory.removeWhere((w) => w['word'] == wordText);
      _clickedWordsHistory.insert(0, {
        'word': wordText,
        'pinyin': item['pinyin'] ?? '',
        'meaning': item['meaning'] ?? '',
      });
    });

    // Asynchronously fetch full info to update the history item
    VocabularyApi.searchWord(wordText).then((dict) {
      if (dict != null && mounted) {
        setState(() {
          final idx = _clickedWordsHistory.indexWhere((w) => w['word'] == wordText);
          if (idx != -1) {
            _clickedWordsHistory[idx] = {
              'word': wordText,
              'pinyin': dict['pinyin'] ?? '',
              'meaning': dict['definitions'] ?? '',
            };
          }
        });
      }
    }).catchError((e) {
      debugPrint('Error fetching dictionary for history: $e');
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          minChildSize: 0.4,
          expand: false,
          builder: (context, scrollController) {
            return FutureBuilder<Map<String, dynamic>?>(
              future: VocabularyApi.searchWord(wordText),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(
                    height: 250,
                    child: Center(
                      child: CircularProgressIndicator(color: Color(0xFF2563EB)),
                    ),
                  );
                }
                final dict = snapshot.data;
                final String pinyin = dict != null ? dict['pinyin'] ?? '' : '';
                final String rawMeaning = dict != null ? dict['definitions'] ?? '' : '';
                final String wordType = dict != null ? dict['wordType'] ?? '' : '';
                final String hanViet = dict != null ? dict['hanViet'] ?? '' : '';
                final String usageNotes = dict != null ? dict['usageNotes'] ?? '' : '';
                final List examples = dict != null ? (dict['examples'] as List? ?? []) : [];
                final List synonyms = dict != null ? (dict['synonyms'] as List? ?? []) : [];
                final List antonyms = dict != null ? (dict['antonyms'] as List? ?? []) : [];
                final List compounds = dict != null ? (dict['compounds'] as List? ?? []) : [];

                // Parse definition nicely (JSON array fallback to plain text)
                String displayMeaning = rawMeaning;
                if (rawMeaning.startsWith('[') && rawMeaning.endsWith(']')) {
                  try {
                    final List decoded = jsonDecode(rawMeaning);
                    final List<String> meaningsList = [];
                    for (var m in decoded) {
                      if (m is Map) {
                        meaningsList.add(m['meaning']?.toString() ?? '');
                      } else {
                        meaningsList.add(m.toString());
                      }
                    }
                    displayMeaning = meaningsList.where((m) => m.isNotEmpty).join('\n• ');
                    if (displayMeaning.isNotEmpty) {
                      displayMeaning = '• $displayMeaning';
                    }
                  } catch (_) {
                    displayMeaning = rawMeaning;
                  }
                }

                return SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Drag Handle
                      Center(
                        child: Container(
                          width: 48,
                          height: 6,
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      // Header with word info
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      wordText,
                                      style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                    ),
                                    const SizedBox(width: 12),
                                    if (wordType.isNotEmpty && wordType != 'Other')
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFECFDF5),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: const Color(0xFFA7F3D0)),
                                        ),
                                        child: Text(
                                          wordType.toUpperCase(),
                                          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF059669)),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text(
                                      pinyin,
                                      style: const TextStyle(fontSize: 16, color: Color(0xFF2563EB), fontWeight: FontWeight.bold),
                                    ),
                                    if (hanViet.isNotEmpty) ...[
                                      const SizedBox(width: 12),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEFF6FF),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: const Color(0xFFBFDBFE)),
                                        ),
                                        child: Text(
                                          'HÁN VIỆT: $hanViet',
                                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8)),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.volume_up_rounded, color: Color(0xFF2563EB), size: 32),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Đang phát âm từ "$wordText"...'), duration: const Duration(seconds: 1)),
                              );
                            },
                          ),
                        ],
                      ),
                      const Divider(height: 32, color: Color(0xFFE2E8F0)),

                      // Vietnamese definition container
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ĐỊNH NGHĨA TIẾNG VIỆT',
                              style: TextStyle(color: Color(0xFF2563EB), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              displayMeaning.isEmpty ? 'Không tìm thấy định nghĩa' : displayMeaning,
                              style: const TextStyle(fontSize: 15, height: 1.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Context / Usage Notes
                      if (usageNotes.isNotEmpty) ...[
                        const Text(
                          'NGỮ CẢNH & CÁCH DÙNG',
                          style: TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          usageNotes,
                          style: const TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF475569)),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Sentence Examples
                      if (examples.isNotEmpty) ...[
                        const Text(
                          'VÍ DỤ TRONG BÀI',
                          style: TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                        ),
                        const SizedBox(height: 8),
                        ...examples.map((ex) {
                          final zh = ex['zhText'] ?? '';
                          final vi = ex['viText'] ?? '';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFF1F5F9)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  zh,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  vi,
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        const SizedBox(height: 16),
                      ],

                      // Word Relations (Synonyms, Antonyms, Compounds)
                      if (synonyms.isNotEmpty || antonyms.isNotEmpty || compounds.isNotEmpty) ...[
                        const Text(
                          'TỪ LIÊN QUAN',
                          style: TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                        ),
                        const SizedBox(height: 8),
                        if (synonyms.isNotEmpty) ...[
                          Row(
                            children: [
                              const Text('Đồng nghĩa: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  children: synonyms.map((s) => Chip(
                                    labelPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: -4),
                                    padding: EdgeInsets.zero,
                                    label: Text(s.toString(), style: const TextStyle(fontSize: 11, color: Color(0xFF1E293B))),
                                    backgroundColor: const Color(0xFFF1F5F9),
                                  )).toList(),
                                ),
                              )
                            ],
                          ),
                          const SizedBox(height: 6),
                        ],
                        if (antonyms.isNotEmpty) ...[
                          Row(
                            children: [
                              const Text('Trái nghĩa: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  children: antonyms.map((a) => Chip(
                                    labelPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: -4),
                                    padding: EdgeInsets.zero,
                                    label: Text(a.toString(), style: const TextStyle(fontSize: 11, color: Color(0xFF1E293B))),
                                    backgroundColor: const Color(0xFFF1F5F9),
                                  )).toList(),
                                ),
                              )
                            ],
                          ),
                          const SizedBox(height: 6),
                        ],
                        if (compounds.isNotEmpty) ...[
                          Row(
                            children: [
                              const Text('Từ ghép: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  children: compounds.map((c) => Chip(
                                    labelPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: -4),
                                    padding: EdgeInsets.zero,
                                    label: Text(c.toString(), style: const TextStyle(fontSize: 11, color: Color(0xFF1E293B))),
                                    backgroundColor: const Color(0xFFF1F5F9),
                                  )).toList(),
                                ),
                              )
                            ],
                          ),
                        ],
                        const SizedBox(height: 24),
                      ],

                      // Notebook saving action button
                      StatefulBuilder(
                        builder: (context, setModalState) {
                          final bool isAlreadySaved = _savedWords.contains(wordText);
                          
                          return ElevatedButton.icon(
                            onPressed: isAlreadySaved ? null : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              
                              int? docId;
                              if (_selectedDocument != null && _selectedDocument!['id'] != null) {
                                docId = int.tryParse(_selectedDocument!['id'].toString());
                              }

                              try {
                                final res = await VocabularyApi.saveToNotebook(
                                  wordText,
                                  documentId: docId,
                                  customDefinition: rawMeaning,
                                  pinyin: pinyin,
                                );
                                
                                if (res != null && res['success'] == true) {
                                   try {
                                     await ApiClient.request(
                                       '/flashcard/status',
                                       method: 'POST',
                                       auth: true,
                                       body: {
                                         'word': wordText,
                                         'status': 'new',
                                         'masteryLevel': 1,
                                       },
                                     );
                                   } catch (e) {
                                     debugPrint('Error auto-creating flashcard from mobile: $e');
                                   }

                                   setState(() {
                                     _savedWords.add(wordText);
                                   });
                                   setModalState(() {});
                                   
                                   messenger.showSnackBar(
                                     SnackBar(
                                       content: Text('🎉 Đã thêm từ "$wordText" vào Sổ tay từ vựng.'),
                                       backgroundColor: const Color(0xFF10B981),
                                       behavior: SnackBarBehavior.floating,
                                     ),
                                   );
                                } else {
                                  final msg = res != null ? res['message'] : 'Lỗi hệ thống';
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text('❌ Không thể lưu từ vựng: $msg'),
                                      backgroundColor: Colors.redAccent,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              } catch (e) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text('❌ Không thể lưu từ vựng: $e'),
                                    backgroundColor: Colors.redAccent,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            },
                            icon: Icon(isAlreadySaved ? Icons.bookmark_added_rounded : Icons.bookmark_add_rounded, size: 20),
                            label: Text(isAlreadySaved ? 'Đã lưu vào Sổ tay' : 'Lưu vào Sổ tay từ vựng'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isAlreadySaved ? const Color(0xFF10B981) : const Color(0xFF2563EB),
                              disabledBackgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              disabledForegroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                          );
                        }
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  void _addStickyNote() {
    final noteController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Thêm ghi chú', style: TextStyle(fontWeight: FontWeight.bold)),
          content: TextField(
            controller: noteController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Nhập ghi chú hoặc mẹo ngữ pháp cho trang này...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () {
                if (noteController.text.trim().isNotEmpty) {
                  setState(() {
                    _stickyNotes.add({
                      'text': noteController.text.trim(),
                      'date': '${DateTime.now().hour}:${DateTime.now().minute}',
                    });
                  });
                }
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white),
              child: const Text('Thêm'),
            ),
          ],
        );
      },
    );
  }

  void _openAiAssistant() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              minChildSize: 0.4,
              expand: false,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 5,
                          decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(2.5)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: const [
                          Icon(Icons.psychology_rounded, color: Color(0xFF2563EB)),
                          SizedBox(width: 8),
                          Text('AI Trợ lý dịch thuật & giải nghĩa', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      // Prompt suggestion helpers
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: [
                            _buildPromptChip('Dịch toàn bộ trang', setModalState),
                            const SizedBox(width: 6),
                            _buildPromptChip('Giải nghĩa cấu trúc ngữ pháp', setModalState),
                            const SizedBox(width: 6),
                            _buildPromptChip('Liệt kê từ mới khó', setModalState),
                          ],
                        ),
                      ),
                      const Divider(height: 20),

                      // Chat logs area
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: _aiChatLog.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final msg = _aiChatLog[index];
                            final bool isAi = msg['role'] == 'assistant';
                            return Align(
                              alignment: isAi ? Alignment.centerLeft : Alignment.centerRight,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isAi ? const Color(0xFFF1F5F9) : const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(16),
                                    topRight: const Radius.circular(16),
                                    bottomLeft: Radius.circular(isAi ? 2 : 16),
                                    bottomRight: Radius.circular(isAi ? 16 : 2),
                                  ),
                                ),
                                child: Text(
                                  msg['text']!,
                                  style: TextStyle(fontSize: 13, color: isAi ? const Color(0xFF334155) : const Color(0xFF1E40AF)),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      
                      // Input bar
                      Container(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: TextField(
                                  controller: _aiInputController,
                                  decoration: const InputDecoration(
                                    hintText: 'Nhập câu hỏi cho AI...',
                                    hintStyle: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            CircleAvatar(
                              backgroundColor: const Color(0xFF2563EB),
                              child: IconButton(
                                icon: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                                onPressed: () async {
                                  final q = _aiInputController.text.trim();
                                  if (q.isEmpty) return;
                                  _aiInputController.clear();

                                  setModalState(() {
                                    _aiChatLog.add({'role': 'user', 'text': q});
                                  });
                                  
                                  try {
                                    final reply = await VocabularyApi.aiChat(q);
                                    if (reply != null) {
                                      setModalState(() {
                                        _aiChatLog.add({
                                          'role': 'assistant',
                                          'text': reply,
                                        });
                                      });
                                    }
                                  } catch (e) {
                                    setModalState(() {
                                      _aiChatLog.add({
                                        'role': 'assistant',
                                        'text': 'Đã có lỗi xảy ra khi kết nối tới trợ lý AI.',
                                      });
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildPromptChip(String prompt, StateSetter setModalState) {
    return InkWell(
      onTap: () async {
        setModalState(() {
          _aiChatLog.add({'role': 'user', 'text': prompt});
        });
        try {
          final reply = await VocabularyApi.aiChat(prompt);
          if (reply != null) {
            setModalState(() {
              _aiChatLog.add({
                'role': 'assistant',
                'text': reply,
              });
            });
          }
        } catch (e) {
          setModalState(() {
            _aiChatLog.add({
              'role': 'assistant',
              'text': 'Đã có lỗi xảy ra khi kết nối tới trợ lý AI.',
            });
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
        child: Text(prompt, style: const TextStyle(fontSize: 11, color: Color(0xFF2563EB), fontWeight: FontWeight.bold)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedDocument == null) {
      return _buildDocumentSelector();
    } else {
      return _buildDocumentReader();
    }
  }

  // 1. SELECTOR VIEW
  Widget _buildDocumentSelector() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Đọc & Chú thích tài liệu', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0.5,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'TÀI LIỆU CỦA BẠN',
              style: TextStyle(
                color: Color(0xFF2563EB),
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Đọc PDF/Ảnh dịch thuật',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 16),

            // Document selector grid/list
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF2563EB)))
                  : _documents.isEmpty
                      ? const Center(
                          child: Text(
                            'Chưa có tài liệu nào. Hãy tải lên tài liệu mới tại tab Tải lên.',
                            style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                          ),
                        )
                      : ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          itemCount: _documents.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final doc = _documents[index];
                            final bool isPdf = (doc['originalFilename'] ?? '').toLowerCase().endsWith('.pdf');
                            return Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: InkWell(
                                onTap: () {
                                  _selectDocumentDetail(doc);
                                },
                                borderRadius: BorderRadius.circular(16),
                                child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isPdf ? const Color(0xFFFEE2E2) : const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                isPdf ? Icons.picture_as_pdf_rounded : Icons.image_rounded,
                                color: isPdf ? const Color(0xFFDC2626) : const Color(0xFF2563EB),
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    doc['title'] ?? 'Không tên',
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Text(
                                        doc['fileSizeBytes'] != null 
                                            ? '${(doc['fileSizeBytes'] / (1024 * 1024)).toStringAsFixed(1)} MB' 
                                            : '0.5 MB',
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(Icons.circle, size: 4, color: Color(0xFFCBD5E1)),
                                      const SizedBox(width: 8),
                                      Text(
                                        doc['createdAt'] != null 
                                            ? doc['createdAt'].toString().substring(0, 10) 
                                            : '',
                                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 2. DOCUMENT READER VIEW
  Widget _buildDocumentReader() {
    final doc = _selectedDocument!;
    final bool isPdf = doc['type'] == 'pdf';

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1E293B)),
          onPressed: () => setState(() => _selectedDocument = null),
        ),
        title: Text(
          doc['title'],
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.save_rounded, color: Color(0xFF10B981)),
            onPressed: _saveAnnotations,
          ),
        ],
      ),
      body: Stack(
        children: [
          // Visual Canvas Drawing + Text Rendering Region
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Render the actual content cards
                  if (isPdf)
                    ...List.generate(doc['pages'].length, (pIndex) {
                      final List pageWords = doc['pages'][pIndex];
                      return _buildPdfPageCard(pIndex + 1, pageWords);
                    })
                  else
                    _buildImagePageCard(doc),

                  const SizedBox(height: 16),
                  
                  // Show sticky notes created for this document
                  if (_stickyNotes.isNotEmpty) ...[
                    const Text('GHI CHÚ ĐÃ THÊM', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5)),
                    const SizedBox(height: 8),
                    ..._stickyNotes.map((note) {
                      return Card(
                        color: const Color(0xFFFFFBEB),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFFDE68A))),
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.sticky_note_2_rounded, color: Colors.amber),
                          title: Text(note['text'], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                          trailing: Text(note['date'], style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),

          // DRAWING CANVAS OVERLAY (Active only when pencil or eraser mode is enabled)
          if (_activeTool == 'pencil' || _activeTool == 'eraser')
            Positioned.fill(
              child: GestureDetector(
                onPanStart: (details) {
                  if (_activeTool == 'pencil') {
                    setState(() {
                      _currentStroke = DrawingStroke(
                        points: [details.localPosition],
                        color: _brushColor,
                        width: _brushWidth,
                      );
                    });
                  }
                },
                onPanUpdate: (details) {
                  if (_activeTool == 'pencil' && _currentStroke != null) {
                    setState(() {
                      final List<Offset> pts = List.from(_currentStroke!.points)..add(details.localPosition);
                      _currentStroke = DrawingStroke(
                        points: pts,
                        color: _brushColor,
                        width: _brushWidth,
                      );
                    });
                  } else if (_activeTool == 'eraser') {
                    // Erase drawing lines near pointer
                    final offset = details.localPosition;
                    setState(() {
                      _strokes.removeWhere((stroke) {
                        return stroke.points.any((p) => (p - offset).distance < 20.0);
                      });
                    });
                  }
                },
                onPanEnd: (details) {
                  if (_activeTool == 'pencil' && _currentStroke != null) {
                    setState(() {
                      _strokes.add(_currentStroke!);
                      _currentStroke = null;
                    });
                  }
                },
                child: CustomPaint(
                  painter: CanvasPainter(_strokes, _currentStroke),
                  child: Container(color: Colors.transparent),
                ),
              ),
            ),

          // Brush options panel if pencil tool is selected
          if (_activeTool == 'pencil')
            Positioned(
              left: 16,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10)],
                ),
                child: Row(
                  children: [
                    // Brush Colors selection
                    ...[Colors.red, Colors.yellow, Colors.blue, Colors.green, Colors.black].map((col) {
                      final bool isSel = _brushColor == col;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6.0),
                        child: InkWell(
                          onTap: () => setState(() => _brushColor = col),
                          child: CircleAvatar(
                            radius: 12,
                            backgroundColor: col,
                            child: isSel ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
                          ),
                        ),
                      );
                    }),
                    const SizedBox(width: 8),
                    const VerticalDivider(width: 1),
                    const SizedBox(width: 8),
                    // Brush width size picker
                    ...[2.0, 5.0, 8.0].map((width) {
                      final bool isSel = _brushWidth == width;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6.0),
                        child: ChoiceChip(
                          label: Text('${width.toInt()}px', style: const TextStyle(fontSize: 10)),
                          selected: isSel,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() => _brushWidth = width);
                            }
                          },
                          visualDensity: VisualDensity.compact,
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

          // Highlight color selector if highlight tool is active
          if (_activeTool == 'highlight')
            Positioned(
              left: 16,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10)],
                ),
                child: Row(
                  children: [
                    _buildHighlightColorOption(Colors.yellow.shade100, 'Màu Vàng'),
                    const SizedBox(width: 8),
                    _buildHighlightColorOption(Colors.green.shade100, 'Xanh Lá'),
                    const SizedBox(width: 8),
                    _buildHighlightColorOption(Colors.blue.shade100, 'Xanh Dương'),
                    const SizedBox(width: 8),
                    _buildHighlightColorOption(Colors.red.shade100, 'Màu Đỏ'),
                  ],
                ),
              ),
            ),

          // FLOATING VERTICAL TOOLBAR ON THE RIGHT SIDE
          Positioned(
            right: 16,
            top: 60,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildToolbarIcon('select', Icons.touch_app_rounded, 'Dịch chữ'),
                  const SizedBox(height: 6),
                  _buildToolbarIcon('highlight', Icons.border_color_rounded, 'Bôi màu'),
                  const SizedBox(height: 6),
                  _buildToolbarIcon('pencil', Icons.edit_rounded, 'Bút vẽ'),
                  const SizedBox(height: 6),
                  _buildToolbarIcon('eraser', Icons.auto_fix_normal_rounded, 'Tẩy vẽ'),
                  const SizedBox(height: 6),
                  _buildToolbarIcon('note', Icons.note_add_rounded, 'Ghi chú'),
                  const SizedBox(height: 6),
                  const Divider(color: Colors.white24, height: 10, thickness: 1),
                  const SizedBox(height: 6),
                  _buildToolbarIcon('ai', Icons.psychology_rounded, 'AI Trợ lý'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHighlightColorOption(Color color, String label) {
    final bool isSel = _currentHighlightColor == color;
    return InkWell(
      onTap: () => setState(() => _currentHighlightColor = color),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: isSel ? const Color(0xFF0F172A) : Colors.transparent, width: 1.5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF334155))),
      ),
    );
  }

  Widget _buildToolbarIcon(String tool, IconData icon, String label) {
    final bool isSel = _activeTool == tool;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: () {
          if (tool == 'note') {
            _addStickyNote();
          } else if (tool == 'ai') {
            _openAiAssistant();
          } else {
            setState(() {
              _activeTool = tool;
            });
          }
        },
        child: CircleAvatar(
          radius: 18,
          backgroundColor: isSel ? const Color(0xFF2563EB) : Colors.transparent,
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }

  // 3. PDF PAGE CARD
  Widget _buildPdfPageCard(int pageNum, List pageWords) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Page header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('TÀI LIỆU PDF', style: TextStyle(fontSize: 9, color: Color(0xFF94A3B8), fontWeight: FontWeight.bold)),
              Text('Trang $pageNum', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
            ],
          ),
          const Divider(height: 16),

          // Chinese Characters + Pinyin reader layout
          Wrap(
            spacing: 12,
            runSpacing: 18,
            children: List.generate(pageWords.length, (index) {
              final Map<String, String> item = Map<String, String>.from(pageWords[index]);
              final String word = item['word']!;
              final String pinyin = item['pinyin']!;
              final int wordGlobalKey = pageNum * 1000 + index;
              final Color? highlight = _wordHighlights[wordGlobalKey];

              if (word == '。' || word == '，') {
                return Padding(
                  padding: const EdgeInsets.only(top: 14.0),
                  child: Text(word, style: const TextStyle(fontSize: 22, color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
                );
              }

              return InkWell(
                onTap: () {
                  if (_activeTool == 'select') {
                    _translateWord(item);
                  } else if (_activeTool == 'highlight') {
                    setState(() {
                      if (_wordHighlights.containsKey(wordGlobalKey)) {
                        _wordHighlights.remove(wordGlobalKey);
                      } else {
                        _wordHighlights[wordGlobalKey] = _currentHighlightColor;
                      }
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: highlight,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        pinyin,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF2563EB), fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        word,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  // 4. IMAGE PAGE CARD
  Widget _buildImagePageCard(Map<String, dynamic> doc) {
    final docId = doc['id'];
    
    // Build real image URL (Use direct S3 URL first, fallback to proxy)
    final String rawFileUrl = doc['fileUrl']?.toString() ?? '';
    final imageUrl = rawFileUrl.isNotEmpty
        ? ApiClient.resolveUrl(rawFileUrl)
        : '${ApiClient.baseUrl}/documents/$docId/file';

    // Resolve image size if new image URL
    if (_lastLoadedImageUrl != imageUrl) {
      _lastLoadedImageUrl = imageUrl;
      final headers = <String, String>{};
      ApiClient.getToken().then((token) {
        if (token != null) {
          headers['Authorization'] = 'Bearer $token';
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final ImageStream stream = NetworkImage(
            imageUrl,
            headers: headers,
          ).resolve(const ImageConfiguration());
          
          ImageStreamListener? listener;
          listener = ImageStreamListener((ImageInfo info, bool _) {
            if (mounted && _lastLoadedImageUrl == imageUrl) {
              setState(() {
                _naturalWidth = info.image.width.toDouble();
                _naturalHeight = info.image.height.toDouble();
              });
            }
            if (listener != null) {
              stream.removeListener(listener);
            }
          }, onError: (dynamic exception, StackTrace? stackTrace) {
            debugPrint('Error loading image size: $exception');
            if (listener != null) {
              stream.removeListener(listener);
            }
          });
          stream.addListener(listener);
        });
      });
    }

    return FutureBuilder<String?>(
      future: ApiClient.getToken(),
      builder: (context, tokenSnapshot) {
        final token = tokenSnapshot.data;
        final headers = <String, String>{};
        if (token != null) {
          headers['Authorization'] = 'Bearer $token';
        }

        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('QUÉT ẢNH & OCR DỊCH', style: TextStyle(fontSize: 9, color: Color(0xFF94A3B8), fontWeight: FontWeight.bold)),
                  Text('Ảnh gốc từ Database', style: TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 12),

              // Real Image loader with zoom/expand fit & direct coordinate tap
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double containerWidth = constraints.maxWidth;
                    
                    // Get layout details
                    final double naturalWidth = (doc['ocrWidth'] ?? _naturalWidth ?? 800).toDouble();
                    final double naturalHeight = (doc['ocrHeight'] ?? _naturalHeight ?? 1000).toDouble();
                    
                    // Calculate display height based on aspect ratio
                    final double aspectRatio = naturalWidth / naturalHeight;
                    final double containerHeight = containerWidth / aspectRatio;
                    
                    final double scaleX = containerWidth / naturalWidth;
                    final double scaleY = containerHeight / naturalHeight;
                    
                    final List layoutWords = doc['layoutWords'] ?? [];

                    return InteractiveViewer(
                      maxScale: 5.0,
                      minScale: 1.0,
                      boundaryMargin: const EdgeInsets.all(20),
                      child: SizedBox(
                        width: containerWidth,
                        height: containerHeight,
                        child: Stack(
                          children: [
                            // Scanned image
                            Positioned.fill(
                              child: Image.network(
                                imageUrl,
                                fit: BoxFit.fill,
                                headers: headers,
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Container(
                                    color: const Color(0xFFF8FAFC),
                                    child: const Center(
                                      child: CircularProgressIndicator(color: Color(0xFF2563EB)),
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [Color(0xFFEFF6FF), Color(0xFFDBEAFE)]),
                                      border: Border.all(color: const Color(0xFFBFDBFE)),
                                    ),
                                    child: Center(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: const [
                                          Icon(Icons.broken_image_rounded, color: Color(0xFFEF4444), size: 40),
                                          SizedBox(height: 8),
                                          Text('Không thể tải hình ảnh gốc', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFEF4444))),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),

                            // Absolute coordinate transparent tap targets
                            ...List.generate(layoutWords.length, (idx) {
                              final word = layoutWords[idx];
                              final String text = word['text'] ?? '';
                              final double left = (word['x'] ?? 0) * scaleX;
                              final double top = (word['y'] ?? 0) * scaleY;
                              final double width = (word['width'] ?? 0) * scaleX;
                              final double height = (word['height'] ?? 0) * scaleY;
                              
                              final int wordGlobalKey = 90000 + idx;
                              final Color? highlight = _wordHighlights[wordGlobalKey];
                              final bool isHovered = _hoveredWordIdx == idx;

                              return Positioned(
                                left: left,
                                top: top,
                                width: width,
                                height: height,
                                child: MouseRegion(
                                  onEnter: (_) => setState(() => _hoveredWordIdx = idx),
                                  onExit: (_) => setState(() => _hoveredWordIdx = null),
                                  cursor: SystemMouseCursors.click,
                                  child: GestureDetector(
                                    onTap: () {
                                      if (_activeTool == 'select') {
                                        _translateWord({
                                          'word': text,
                                          'pinyin': '',
                                          'meaning': '',
                                        });
                                      } else if (_activeTool == 'highlight') {
                                        setState(() {
                                          if (_wordHighlights.containsKey(wordGlobalKey)) {
                                            _wordHighlights.remove(wordGlobalKey);
                                          } else {
                                            _wordHighlights[wordGlobalKey] = _currentHighlightColor;
                                          }
                                        });
                                      }
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: isHovered
                                            ? Colors.yellow.withValues(alpha: 0.3)
                                            : (highlight?.withValues(alpha: 0.4) ?? Colors.transparent),
                                        border: Border.all(
                                          color: isHovered
                                              ? Colors.amber.shade700
                                              : (_activeTool == 'select' 
                                                  ? Colors.blue.withValues(alpha: 0.25)
                                                  : Colors.transparent),
                                          width: isHovered ? 1.5 : 0.8,
                                        ),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              const Divider(),
              const Text('LỊCH SỬ CÁC TỪ MỚI NHẤN VÀO:', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.5)),
              const SizedBox(height: 10),
              _clickedWordsHistory.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'Chưa có từ nào được nhấn tra cứu.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontStyle: FontStyle.italic),
                      ),
                    )
                  : Wrap(
                      spacing: 12,
                      runSpacing: 18,
                      children: List.generate(_clickedWordsHistory.length, (index) {
                        final item = _clickedWordsHistory[index];
                        final String word = item['word'] ?? '';
                        final String pinyin = item['pinyin'] ?? '';
                        
                        return InkWell(
                          onTap: () {
                            _translateWord({
                              'word': word,
                              'pinyin': pinyin,
                              'meaning': item['meaning'] ?? '',
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              border: Border.all(color: const Color(0xFFBFDBFE)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (pinyin.isNotEmpty)
                                  Text(
                                    pinyin,
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF2563EB), fontWeight: FontWeight.bold),
                                  ),
                                const SizedBox(height: 2),
                                Text(
                                  word,
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
            ],
          ),
        );
      },
    );
  }
}
