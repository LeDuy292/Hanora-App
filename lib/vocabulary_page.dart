import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'services/vocabulary_api.dart';
import 'services/flashcard_api.dart';
import 'utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VocabularyPage extends StatefulWidget {
  final VoidCallback? onFlashcardsChanged;

  const VocabularyPage({super.key, this.onFlashcardsChanged});

  @override
  State<VocabularyPage> createState() => VocabularyPageState();
}

class VocabularyPageState extends State<VocabularyPage> {
  final FlutterTts _tts = FlutterTts();
  List<Map<String, dynamic>> _vocabList = [];
  List<Map<String, dynamic>> _filteredVocabList = [];

  // Selection
  final Set<String> _selectedItems = {};

  // Stars / Favorites local persistence
  final Set<String> _starredWords = {};

  // Search & Filter
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _sourceFilter = 'Tất cả';
  String _difficultyFilter =
      'Tất cả'; // 'Tất cả', 'Dễ' (srsLevel >= 4), 'Vừa' (srsLevel 1-3), 'Khó' (srsLevel == 0)
  String _stateFilter = 'Tất cả'; // 'Tất cả', 'Đã biết', 'Đang học', 'Chưa học'
  bool _onlyStarredFilter = false;

  bool _isLoading = false;

  // Pagination
  int _currentPage = 1;
  int _pageSize = 10;

  // Unique document titles for source filter
  List<String> _sourceDocuments = ['Tất cả'];

  @override
  void initState() {
    super.initState();
    _loadStarredWords().then((_) => loadVocabulary());
  }

  Future<void> _loadStarredWords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('hanora-starred-words') ?? [];
      if (mounted) {
        setState(() {
          _starredWords.clear();
          _starredWords.addAll(list);
        });
      }
    } catch (e) {
      debugPrint('Error loading starred words: $e');
    }
  }

  Future<void> _saveStarredWords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('hanora-starred-words', _starredWords.toList());
    } catch (e) {
      debugPrint('Error saving starred words: $e');
    }
  }

  void _toggleStar(String word) {
    setState(() {
      if (_starredWords.contains(word)) {
        _starredWords.remove(word);
      } else {
        _starredWords.add(word);
      }
    });
    _saveStarredWords();
    _runFilter();
  }

  Future<void> loadVocabulary() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final data = await VocabularyApi.getNotebookWords();
      if (data != null && data.isNotEmpty) {
        final List<Map<String, dynamic>>
        mapped = List<Map<String, dynamic>>.from(
          data.map((item) {
            final rawTranslation = item['translation']?.toString() ?? '';
            String displayMeaning = rawTranslation;
            if (rawTranslation.startsWith('[') &&
                rawTranslation.endsWith(']')) {
              try {
                final List decoded = jsonDecode(rawTranslation);
                final List<String> meaningsList = [];
                for (var m in decoded) {
                  if (m is Map) {
                    meaningsList.add(m['meaning']?.toString() ?? '');
                  } else {
                    meaningsList.add(m.toString());
                  }
                }
                displayMeaning = meaningsList
                    .where((m) => m.isNotEmpty)
                    .join(', ');
              } catch (_) {}
            }

            final String docTitle = normalizeVietnameseText(
              item['documentTitle']?.toString() ?? 'Chưa xác định',
            );
            final String wordText = item['text']?.toString() ?? '';
            final int srsLevel =
                int.tryParse(item['srsLevel']?.toString() ?? '0') ?? 0;
            final String nextReview = item['nextReviewDate']?.toString() ?? '';

            return {
              'id': item['id']?.toString() ?? '',
              'userVocabularyId': item['userVocabularyId']?.toString() ?? '',
              'word': wordText,
              'pinyin': normalizeVietnameseText(
                item['pinyin']?.toString() ?? '',
              ),
              'meaning': normalizeVietnameseText(displayMeaning),
              'srsLevel': srsLevel,
              'nextReviewDate': nextReview,
              'documentTitle': docTitle,
              'starred': _starredWords.contains(wordText),
            };
          }),
        );

        // Extract unique document titles
        final List<String> docs = ['Tất cả'];
        for (var item in mapped) {
          final String doc = item['documentTitle'] ?? 'Chưa xác định';
          if (!docs.contains(doc)) {
            docs.add(doc);
          }
        }

        if (mounted) {
          setState(() {
            _vocabList = mapped;
            _sourceDocuments = docs;
          });
          _runFilter();
        }
      } else {
        if (mounted) {
          setState(() {
            _vocabList = [];
            _sourceDocuments = ['Tất cả'];
            _filteredVocabList = [];
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading vocab: $e');
      if (mounted) {
        setState(() {
          _vocabList = [];
          _sourceDocuments = ['Tất cả'];
          _filteredVocabList = [];
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _runFilter() {
    List<Map<String, dynamic>> results = List.from(_vocabList);

    // 1. Search Query Match
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase().trim();
      results = results.where((item) {
        return (item['word']?.toLowerCase().contains(q) ?? false) ||
            (item['pinyin']?.toLowerCase().contains(q) ?? false) ||
            (item['meaning']?.toLowerCase().contains(q) ?? false);
      }).toList();
    }

    // 2. Document Source Filter
    if (_sourceFilter != 'Tất cả') {
      results = results
          .where((item) => item['documentTitle'] == _sourceFilter)
          .toList();
    }

    // 3. Difficulty Filter
    if (_difficultyFilter != 'Tất cả') {
      results = results.where((item) {
        final int srs = item['srsLevel'] ?? 0;
        if (_difficultyFilter == 'Dễ') return srs >= 4;
        if (_difficultyFilter == 'Vừa') return srs > 0 && srs < 4;
        if (_difficultyFilter == 'Khó') return srs == 0;
        return true;
      }).toList();
    }

    // 4. Learning State Filter
    if (_stateFilter != 'Tất cả') {
      results = results.where((item) {
        final int srs = item['srsLevel'] ?? 0;
        if (_stateFilter == 'Đã biết') return srs >= 4;
        if (_stateFilter == 'Đang học') return srs > 0 && srs < 4;
        if (_stateFilter == 'Chưa học') return srs == 0;
        return true;
      }).toList();
    }

    // 5. Starred Filter
    if (_onlyStarredFilter) {
      results = results
          .where((item) => _starredWords.contains(item['word']))
          .toList();
    }

    setState(() {
      _filteredVocabList = results;
      // Reset to first page if page is out of bounds
      final int maxPages = (results.length / _pageSize).ceil();
      if (_currentPage > maxPages && maxPages > 0) {
        _currentPage = maxPages;
      } else if (maxPages == 0) {
        _currentPage = 1;
      }
    });
  }

  void _deleteVocab(String userVocabularyId, String wordText) async {
    final id = int.tryParse(userVocabularyId);
    setState(() {
      _vocabList.removeWhere((v) => v['userVocabularyId'] == userVocabularyId);
      _filteredVocabList.removeWhere(
        (v) => v['userVocabularyId'] == userVocabularyId,
      );
    });
    if (id != null) {
      try {
        await VocabularyApi.deleteWord(id);
      } catch (e) {
        debugPrint('Error deleting vocab: $e');
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã xóa từ "$wordText" khỏi sổ tay.'),
        backgroundColor: const Color(0xFFAF382B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _bulkDelete() async {
    if (_selectedItems.isEmpty) return;
    final List<int> ids = _selectedItems
        .map((idStr) {
          final item = _vocabList.firstWhere(
            (v) => v['id'] == idStr,
            orElse: () => {},
          );
          return int.tryParse(item['userVocabularyId']?.toString() ?? '');
        })
        .where((id) => id != null)
        .cast<int>()
        .toList();

    final int count = ids.length;

    setState(() {
      _vocabList.removeWhere((v) => _selectedItems.contains(v['id']));
      _selectedItems.clear();
    });
    _runFilter();

    if (ids.isNotEmpty) {
      try {
        await VocabularyApi.bulkDeleteWords(ids);
      } catch (e) {
        debugPrint('Error bulk deleting: $e');
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('🎉 Đã xóa hàng loạt $count từ khỏi sổ tay.'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _createFlashcardDeck() {
    if (_selectedItems.isEmpty) return;

    final List<String> words = _selectedItems
        .map((idStr) {
          final item = _vocabList.firstWhere(
            (v) => v['id'] == idStr,
            orElse: () => {},
          );
          return (item['word'] ?? '').toString().trim();
        })
        .where((word) => word.isNotEmpty)
        .toSet()
        .toList();

    if (words.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không tìm thấy từ hợp lệ để tạo bộ thẻ.'),
        ),
      );
      return;
    }

    final deckNameController = TextEditingController(
      text: 'Bộ thẻ ôn tập ${DateTime.now().day}/${DateTime.now().month}',
    );
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tạo Bộ thẻ mới'),
          content: TextField(
            controller: deckNameController,
            decoration: const InputDecoration(
              labelText: 'Tên bộ thẻ',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                final deckName = deckNameController.text.trim();
                if (deckName.isNotEmpty) {
                  Navigator.pop(context);
                  setState(() => _isLoading = true);
                  try {
                    final res = await FlashcardApi.bulkAddCards(
                      newDeckName: deckName,
                      words: words,
                    );
                    if (res?['success'] != true) {
                      throw Exception('Backend không thêm được từ vào bộ thẻ.');
                    }

                    widget.onFlashcardsChanged?.call();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '🎉 Đã tạo bộ thẻ "$deckName" với ${words.length} từ thành công!',
                          ),
                          backgroundColor: const Color(0xFF10B981),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  } catch (e) {
                    debugPrint('Error creating deck: $e');
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Không thể tạo bộ thẻ: ${e.toString().replaceFirst('Exception: ', '')}',
                          ),
                          backgroundColor: const Color(0xFFDC2626),
                        ),
                      );
                    }
                  } finally {
                    if (mounted) {
                      setState(() {
                        _isLoading = false;
                        _selectedItems.clear();
                      });
                    }
                  }
                }
              },
              child: const Text('Tạo'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _playTTS(String text) async {
    try {
      await _tts.stop();
      await _tts.setLanguage('zh-CN');
      await _tts.setSpeechRate(0.42);
      await _tts.speak(text);
    } catch (error) {
      debugPrint('Error playing TTS: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thiết bị chưa hỗ trợ phát âm tiếng Trung.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tts.stop();
    super.dispose();
  }

  // Mojibake Vietnamese text normalization
  static final Map<int, int> _windows1252ByteMap = {
    0x20AC: 0x80,
    0x201A: 0x82,
    0x0192: 0x83,
    0x201E: 0x84,
    0x2026: 0x85,
    0x2020: 0x86,
    0x2021: 0x87,
    0x02C6: 0x88,
    0x2030: 0x89,
    0x0160: 0x8A,
    0x2039: 0x8B,
    0x0152: 0x8C,
    0x017D: 0x8E,
    0x2018: 0x91,
    0x2019: 0x92,
    0x201C: 0x93,
    0x201D: 0x94,
    0x2022: 0x95,
    0x2013: 0x96,
    0x2014: 0x97,
    0x02DC: 0x98,
    0x2122: 0x99,
    0x0161: 0x9A,
    0x203A: 0x9B,
    0x0153: 0x9C,
    0x017E: 0x9E,
    0x0178: 0x9F,
  };

  static String normalizeVietnameseText(String value) {
    try {
      if (!value.contains(RegExp(r'[ÃÄÅÆÂÊÔ±½¾¼â]'))) {
        return value;
      }
      List<int> bytes = [];
      for (int i = 0; i < value.length; i++) {
        int code = value.codeUnitAt(i);
        if (code <= 0xFF) {
          bytes.add(code);
        } else if (_windows1252ByteMap.containsKey(code)) {
          bytes.add(_windows1252ByteMap[code]!);
        } else {
          bytes.add(code & 0xFF);
        }
      }
      String decoded = utf8.decode(bytes, allowMalformed: true);
      if (decoded.contains('')) {
        return value;
      }
      return decoded;
    } catch (_) {
      return value;
    }
  }

  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setFilterState) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Bộ lọc nâng cao',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Star Filter
                  SwitchListTile(
                    title: const Text(
                      'Chỉ hiện từ quan trọng (Starred)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    value: _onlyStarredFilter,
                    activeColor: Colors.amber,
                    onChanged: (val) {
                      setFilterState(() {
                        _onlyStarredFilter = val;
                      });
                      setState(() {
                        _onlyStarredFilter = val;
                      });
                      _runFilter();
                    },
                  ),

                  // Source document Filter
                  const Text(
                    'Nguồn tài liệu',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  DropdownButton<String>(
                    value: _sourceFilter,
                    isExpanded: true,
                    items: _sourceDocuments
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setFilterState(() => _sourceFilter = val);
                        setState(() => _sourceFilter = val);
                        _runFilter();
                      }
                    },
                  ),
                  const SizedBox(height: 12),

                  // State Filter
                  const Text(
                    'Trạng thái học tập (SRS)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  DropdownButton<String>(
                    value: _stateFilter,
                    isExpanded: true,
                    items: ['Tất cả', 'Chưa học', 'Đang học', 'Đã biết']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setFilterState(() => _stateFilter = val);
                        setState(() => _stateFilter = val);
                        _runFilter();
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Áp dụng bộ lọc'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Computing paginated list
    final int totalCount = _filteredVocabList.length;
    final int maxPages = (totalCount / _pageSize).ceil();
    final int startIndex = (_currentPage - 1) * _pageSize;
    int endIndex = startIndex + _pageSize;
    if (endIndex > totalCount) endIndex = totalCount;
    final List<Map<String, dynamic>> paginatedList = totalCount > 0
        ? _filteredVocabList.sublist(startIndex, endIndex)
        : [];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Sổ tay từ vựng',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              _onlyStarredFilter ? Icons.star : Icons.star_border,
              color: _onlyStarredFilter ? Colors.amber : Colors.black87,
            ),
            onPressed: () {
              setState(() {
                _onlyStarredFilter = !_onlyStarredFilter;
              });
              _runFilter();
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => loadVocabulary(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter buttons Bar
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      _searchQuery = value;
                      _runFilter();
                    },
                    decoration: InputDecoration(
                      hintText: 'Tìm kiếm từ vựng...',
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(
                    Icons.filter_alt_outlined,
                    color: Colors.blueAccent,
                  ),
                  onPressed: _showFilterOptions,
                ),
              ],
            ),
          ),

          // Selection and Stats Header
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Checkbox(
                      value:
                          paginatedList.isNotEmpty &&
                          paginatedList.every(
                            (item) => _selectedItems.contains(item['id']),
                          ),
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            for (var item in paginatedList) {
                              _selectedItems.add(item['id']);
                            }
                          } else {
                            for (var item in paginatedList) {
                              _selectedItems.remove(item['id']);
                            }
                          }
                        });
                      },
                    ),
                    const Text(
                      'Chọn tất cả',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Tổng cộng: $totalCount từ',
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          // Main list container
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.blueAccent),
                  )
                : paginatedList.isEmpty
                ? const SingleChildScrollView(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 60.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 64,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Không tìm thấy từ vựng nào',
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    itemCount: paginatedList.length,
                    itemBuilder: (context, index) {
                      final vocab = paginatedList[index];
                      final id = vocab['id'] ?? '';
                      final isSelected = _selectedItems.contains(id);
                      final word = vocab['word'] ?? '';

                      return Dismissible(
                        key: Key('${vocab['id']}-$index'),
                        direction: DismissDirection.endToStart,
                        onDismissed: (direction) {
                          _deleteVocab(vocab['userVocabularyId'], word);
                        },
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20.0),
                          decoration: BoxDecoration(
                            color: const Color(0xFFAF382B),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        child: _buildVocabCard(vocab, isSelected),
                      );
                    },
                  ),
          ),

          // Bulk Management actions bar
          if (_selectedItems.isNotEmpty)
            Container(
              color: const Color(0xFFF1F5F9),
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 10.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Đã chọn ${_selectedItems.length} từ',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        icon: const Icon(Icons.style_outlined, size: 16),
                        label: const Text('Tạo bộ thẻ'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _createFlashcardDeck,
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.delete_outline, size: 16),
                        label: const Text('Xóa'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _bulkDelete,
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // Pagination Footer controls
          if (maxPages > 1)
            Container(
              padding: const EdgeInsets.symmetric(
                vertical: 8.0,
                horizontal: 16.0,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _currentPage > 1
                        ? () => setState(() => _currentPage--)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                    label: const Text('Trước'),
                  ),
                  Text(
                    'Trang $_currentPage / $maxPages',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextButton.icon(
                    onPressed: _currentPage < maxPages
                        ? () => setState(() => _currentPage++)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                    label: const Text('Sau'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVocabCard(Map<String, dynamic> vocab, bool isSelected) {
    final String word = vocab['word'] ?? '';
    final String pinyin = vocab['pinyin'] ?? '';
    final int srsLevel = vocab['srsLevel'] ?? 0;
    final String documentTitle = vocab['documentTitle'] ?? 'Chưa xác định';
    final String nextReviewDate = vocab['nextReviewDate'] ?? '';

    // Color code badge for SRS status
    Color badgeColor = Colors.grey.shade500;
    String badgeText = 'Chưa học';
    if (srsLevel >= 4) {
      badgeColor = const Color(0xFF10B981);
      badgeText = 'Đã biết';
    } else if (srsLevel > 0) {
      badgeColor = const Color(0xFF2563EB);
      badgeText = 'Đang học';
    }

    final bool isStarred = _starredWords.contains(word);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? Colors.blue.withOpacity(0.5)
              : Colors.grey.shade100,
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          _showWordDetailsBottomSheet(context, word);
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Checkbox Select
              Checkbox(
                value: isSelected,
                onChanged: (val) {
                  setState(() {
                    if (val == true) {
                      _selectedItems.add(vocab['id']);
                    } else {
                      _selectedItems.remove(vocab['id']);
                    }
                  });
                },
              ),
              const SizedBox(width: 4),

              // Word Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          word,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Noto Sans SC',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '[$pinyin]',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.grey,
                              fontStyle: FontStyle.italic,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      safeString(vocab['meaning']),
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),

                    // Metadata: Source & Next Review Date
                    Row(
                      children: [
                        const Icon(
                          Icons.file_present_outlined,
                          size: 12,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            documentTitle,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (srsLevel > 0 && nextReviewDate.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.event_repeat_rounded,
                            size: 12,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Ôn tập tiếp: $nextReviewDate',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // Badges & Action Buttons
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Star Toggle
                  IconButton(
                    icon: Icon(
                      isStarred ? Icons.star : Icons.star_border,
                      color: isStarred ? Colors.amber : Colors.grey,
                      size: 24,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _toggleStar(word),
                  ),
                  const SizedBox(height: 12),

                  // SRS Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        color: badgeColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // TTS Speaker Button
                  IconButton(
                    icon: const Icon(
                      Icons.volume_up,
                      color: Colors.blueAccent,
                      size: 22,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _playTTS(word),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showWordDetailsBottomSheet(BuildContext context, String wordText) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
                      child: CircularProgressIndicator(
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  );
                }
                final dict = snapshot.data;
                final String pinyin = dict != null ? dict['pinyin'] ?? '' : '';
                final String rawMeaning = dict != null
                    ? dict['definitions'] ?? ''
                    : '';
                final String wordType = dict != null
                    ? dict['wordType'] ?? ''
                    : '';
                final String hanViet = dict != null
                    ? dict['hanViet'] ?? ''
                    : '';
                final String usageNotes = dict != null
                    ? dict['usageNotes'] ?? ''
                    : '';
                final List examples = dict != null
                    ? (dict['examples'] as List? ?? [])
                    : [];
                final List synonyms = dict != null
                    ? (dict['synonyms'] as List? ?? [])
                    : [];
                final List antonyms = dict != null
                    ? (dict['antonyms'] as List? ?? [])
                    : [];
                final List compounds = dict != null
                    ? (dict['compounds'] as List? ?? [])
                    : [];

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
                    displayMeaning = meaningsList
                        .where((m) => m.isNotEmpty)
                        .join('\n• ');
                    if (displayMeaning.isNotEmpty) {
                      displayMeaning = '• $displayMeaning';
                    }
                  } catch (_) {
                    displayMeaning = rawMeaning;
                  }
                }

                return SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.only(
                    left: 24,
                    right: 24,
                    top: 16,
                    bottom: 40,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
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
                                      style: const TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    if (wordType.isNotEmpty &&
                                        wordType != 'Other')
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFECFDF5),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFA7F3D0),
                                          ),
                                        ),
                                        child: Text(
                                          wordType.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF059669),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text(
                                      pinyin,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: Color(0xFF2563EB),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (hanViet.isNotEmpty) ...[
                                      const SizedBox(width: 12),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEFF6FF),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFBFDBFE),
                                          ),
                                        ),
                                        child: Text(
                                          'HÁN VIỆT: $hanViet',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1D4ED8),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.volume_up_rounded,
                              color: Color(0xFF2563EB),
                              size: 32,
                            ),
                            onPressed: () {
                              _playTTS(wordText);
                            },
                          ),
                        ],
                      ),
                      const Divider(height: 32, color: Color(0xFFE2E8F0)),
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
                              style: TextStyle(
                                color: Color(0xFF2563EB),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              displayMeaning.isEmpty
                                  ? 'Không tìm thấy định nghĩa'
                                  : displayMeaning,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (usageNotes.isNotEmpty) ...[
                        const Text(
                          'NGỮ CẢNH & CÁCH DÙNG',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          usageNotes,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (examples.isNotEmpty) ...[
                        const Text(
                          'VÍ DỤ CÂU VĂN',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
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
                              border: Border.all(
                                color: const Color(0xFFF1F5F9),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  zh,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  vi,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        const SizedBox(height: 16),
                      ],
                      if (synonyms.isNotEmpty ||
                          antonyms.isNotEmpty ||
                          compounds.isNotEmpty) ...[
                        const Text(
                          'TỪ LIÊN QUAN',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (synonyms.isNotEmpty) ...[
                          Row(
                            children: [
                              const Text(
                                'Đồng nghĩa: ',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  children: synonyms
                                      .map(
                                        (s) => Chip(
                                          labelPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 4,
                                                vertical: -4,
                                              ),
                                          padding: EdgeInsets.zero,
                                          label: Text(
                                            s.toString(),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF1E293B),
                                            ),
                                          ),
                                          backgroundColor: const Color(
                                            0xFFF1F5F9,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                        ],
                        if (antonyms.isNotEmpty) ...[
                          Row(
                            children: [
                              const Text(
                                'Trái nghĩa: ',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  children: antonyms
                                      .map(
                                        (a) => Chip(
                                          labelPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 4,
                                                vertical: -4,
                                              ),
                                          padding: EdgeInsets.zero,
                                          label: Text(
                                            a.toString(),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF1E293B),
                                            ),
                                          ),
                                          backgroundColor: const Color(
                                            0xFFF1F5F9,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                        ],
                        if (compounds.isNotEmpty) ...[
                          Row(
                            children: [
                              const Text(
                                'Từ ghép: ',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              Expanded(
                                child: Wrap(
                                  spacing: 6,
                                  children: compounds
                                      .map(
                                        (c) => Chip(
                                          labelPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 4,
                                                vertical: -4,
                                              ),
                                          padding: EdgeInsets.zero,
                                          label: Text(
                                            c.toString(),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Color(0xFF1E293B),
                                            ),
                                          ),
                                          backgroundColor: const Color(
                                            0xFFF1F5F9,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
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
}
