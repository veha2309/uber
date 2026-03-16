import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:uber/services/search_history_service.dart';

const _locationIqKey = 'pk.8340d3467a3cd0d0ba12c6deefb73ad0';

class UberSearchBar extends StatefulWidget {
  final void Function(double lat, double lon, String label)? onPlaceSelected;
  final String hintText;
  final String? initialText;
  final String? labelText;

  const UberSearchBar({super.key, this.onPlaceSelected, this.hintText = 'Where to?', this.initialText, this.labelText});

  @override
  State<UberSearchBar> createState() => _UberSearchBarState();
}

class _UberSearchBarState extends State<UberSearchBar> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  Timer? _debounce;
  List<Map<String, dynamic>> _suggestions = [];
  List<SearchPlace> _history = [];
  String? _error;
  bool _loading = false;
  bool _showHistory = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialText != null) {
      _controller.text = widget.initialText!;
    }
    _history = SearchHistoryService.getRecent();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus && _controller.text.length < 3) {
        _showHistory = true;
        _suggestions = [];
      } else if (!_focusNode.hasFocus) {
        _showHistory = false;
      }
      setState(() {});
      _updateOverlay();
    });
  }

  void _updateOverlay() {
    final showList = _suggestions.isNotEmpty || (_showHistory && _history.isNotEmpty) || _error != null;
    if (showList && _focusNode.hasFocus) {
      if (_overlayEntry == null) {
        _overlayEntry = _createOverlayEntry();
        Overlay.of(context).insert(_overlayEntry!);
      } else {
        _overlayEntry?.markNeedsBuild();
      }
    } else {
      _overlayEntry?.remove();
      _overlayEntry = null;
    }
  }

  void _onChanged(String query) {
    _debounce?.cancel();
    if (query.length < 3) {
      setState(() { _suggestions = []; _error = null; _showHistory = true; });
      _updateOverlay();
      return;
    }
    setState(() => _showHistory = false);
    _updateOverlay();
    _debounce = Timer(const Duration(milliseconds: 300), () => _fetchSuggestions(query));
  }

  Future<void> _fetchSuggestions(String query) async {
    setState(() { _loading = true; _error = null; });
    _updateOverlay();
    try {
      final uri = Uri.parse(
        'https://api.locationiq.com/v1/autocomplete?key=$_locationIqKey&q=${Uri.encodeComponent(query)}&limit=5&format=json&countrycodes=in',
      );
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as List;
        if (!mounted) return;
        setState(() {
          _suggestions = data.cast<Map<String, dynamic>>();
          if (_suggestions.isEmpty) _error = 'No results found';
        });
      } else {
        if (!mounted) return;
        setState(() => _error = 'No results found');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Network error');
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
      _updateOverlay();
    }
  }

  Future<void> _onSelect(double lat, double lon, String label) async {
    widget.onPlaceSelected?.call(lat, lon, label);
    _controller.text = label;
    await SearchHistoryService.save(SearchPlace(label: label, lat: lat, lon: lon));
    if (!mounted) return;
    setState(() {
      _suggestions = [];
      _showHistory = false;
      _history = SearchHistoryService.getRecent();
    });
    _updateOverlay();
    _focusNode.unfocus();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    _overlayEntry?.remove();
    _overlayEntry = null;
    super.dispose();
  }

  OverlayEntry _createOverlayEntry() {
    RenderBox renderBox = context.findRenderObject() as RenderBox;
    var size = renderBox.size;

    return OverlayEntry(
      builder: (context) => Positioned(
        width: size.width,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: Offset(0, size.height + 4),
          child: Material(
            color: Colors.transparent,
            child: _buildSuggestions(),
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    final showList = _suggestions.isNotEmpty || (_showHistory && _history.isNotEmpty);
    if (!showList && _error == null) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
          ),
        if (showList)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondary.withOpacity(0.95),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: Theme.of(context).colorScheme.primary.withOpacity(0.54), blurRadius: 12)],
            ),
            child: _suggestions.isNotEmpty
                ? ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _suggestions.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: Theme.of(context).colorScheme.primary.withOpacity(0.1)),
                    itemBuilder: (_, i) {
                      final place = _suggestions[i];
                      return ListTile(
                        dense: true,
                        leading: Icon(Icons.location_on, size: 18, color: Theme.of(context).colorScheme.primary.withOpacity(0.54)),
                        title: Text(
                          place['display_name'] ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.primary.withOpacity(0.7)),
                        ),
                        onTap: () => _onSelect(
                          double.parse(place['lat']),
                          double.parse(place['lon']),
                          place['display_name'] ?? '',
                        ),
                      );
                    },
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                          'RECENT',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.primary.withOpacity(0.38),
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _history.length,
                        separatorBuilder: (_, __) => Divider(height: 1, color: Theme.of(context).colorScheme.primary.withOpacity(0.1)),
                        itemBuilder: (_, i) {
                          final h = _history[i];
                          return ListTile(
                            dense: true,
                            leading: Icon(Icons.history, size: 18, color: Theme.of(context).colorScheme.primary.withOpacity(0.38)),
                            title: Text(
                              h.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.primary.withOpacity(0.7)),
                            ),
                            onTap: () => _onSelect(h.lat, h.lon, h.label),
                          );
                        },
                      ),
                    ],
                  ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0),
        child: TextField(
          controller: _controller,
          focusNode: _focusNode,
          onChanged: _onChanged,
          style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 15),
          decoration: InputDecoration(
            labelText: widget.labelText,
            labelStyle: TextStyle(color: Theme.of(context).colorScheme.primary.withOpacity(0.7), fontSize: 14, fontWeight: FontWeight.w500),
            hintText: widget.hintText,
            hintStyle: TextStyle(color: Theme.of(context).colorScheme.primary.withOpacity(0.38), fontSize: 15),
            prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.primary.withOpacity(0.54)),
            suffixIcon: _loading
                ? Padding(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.primary.withOpacity(0.54)),
                    ),
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Theme.of(context).colorScheme.secondary.withOpacity(0.8),
          ),
        ),
      ),
    );
  }
}
