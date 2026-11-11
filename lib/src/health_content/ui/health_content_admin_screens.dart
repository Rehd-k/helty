import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:helty/src/core/responsive.dart';
import 'package:helty/src/health_content/models/health_content_models.dart';
import 'package:helty/src/health_content/services/health_content_service.dart';
import 'package:helty/src/helper/clinical_image_picker.dart';
import 'package:helty/src/helper/date.formatter.dart';
import 'package:helty/src/services/api_service.dart';

@RoutePage()
class HealthCampaignsAdminScreen extends StatefulWidget {
  const HealthCampaignsAdminScreen({super.key});

  @override
  State<HealthCampaignsAdminScreen> createState() =>
      _HealthCampaignsAdminScreenState();
}

class _HealthCampaignsAdminScreenState
    extends State<HealthCampaignsAdminScreen> {
  final _service = HealthContentService();
  bool _loading = false;
  String? _error;
  List<HealthCampaign> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.listCampaigns();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openEditor([HealthCampaign? existing]) async {
    final result = await showDialog<HealthContentWritePayload>(
      context: context,
      builder: (ctx) => _HealthContentEditorDialog(
        title: existing == null ? 'New campaign' : 'Edit campaign',
        initialTitle: existing?.title ?? '',
        initialBody: existing?.body ?? '',
        initialImageUrl: existing?.imageUrl ?? '',
        initialPublished: existing?.isPublished ?? false,
        initialPublishedAt: existing?.publishedAt,
        initialExpiresAt: existing?.expiresAt,
      ),
    );
    if (result == null) return;
    try {
      if (existing == null) {
        await _service.createCampaign(result);
      } else {
        await _service.updateCampaign(existing.id, result);
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Save failed: $e')));
    }
  }

  Future<void> _delete(HealthCampaign item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete campaign?'),
        content: Text(_healthContentLabel(item.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _service.deleteCampaign(item.id);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Health campaigns'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('New campaign'),
      ),
      body: ResponsiveBody(
        builder: (context, bp) {
          if (_loading && _items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_error != null && _items.isEmpty) {
            return Center(child: Text(_error!));
          }
          if (_items.isEmpty) {
            return const Center(child: Text('No campaigns yet.'));
          }
          return ListView.separated(
            itemCount: _items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final item = _items[i];
              return _HealthContentAdminTile(
                title: item.title,
                imageUrl: item.imageUrl,
                isPublished: item.isPublished,
                publishedAt: item.publishedAt,
                expiresAt: item.expiresAt,
                onEdit: () => _openEditor(item),
                onDelete: () => _delete(item),
              );
            },
          );
        },
      ),
    );
  }
}

@RoutePage()
class HealthNewsAdminScreen extends StatefulWidget {
  const HealthNewsAdminScreen({super.key});

  @override
  State<HealthNewsAdminScreen> createState() => _HealthNewsAdminScreenState();
}

class _HealthNewsAdminScreenState extends State<HealthNewsAdminScreen> {
  final _service = HealthContentService();
  bool _loading = false;
  String? _error;
  List<HealthNewsArticle> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _service.listNews();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openEditor([HealthNewsArticle? existing]) async {
    final result = await showDialog<HealthContentWritePayload>(
      context: context,
      builder: (ctx) => _HealthContentEditorDialog(
        title: existing == null ? 'New news article' : 'Edit news article',
        initialTitle: existing?.title ?? '',
        initialBody: existing?.body ?? '',
        initialImageUrl: existing?.imageUrl ?? '',
        initialPublished: existing?.isPublished ?? false,
        initialPublishedAt: existing?.publishedAt,
        initialExpiresAt: existing?.expiresAt,
      ),
    );
    if (result == null) return;
    try {
      if (existing == null) {
        await _service.createNews(result);
      } else {
        await _service.updateNews(existing.id, result);
      }
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Save failed: $e')));
    }
  }

  Future<void> _delete(HealthNewsArticle item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete news article?'),
        content: Text(_healthContentLabel(item.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _service.deleteNews(item.id);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Health news'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('New article'),
      ),
      body: ResponsiveBody(
        builder: (context, bp) {
          if (_loading && _items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (_error != null && _items.isEmpty) {
            return Center(child: Text(_error!));
          }
          if (_items.isEmpty) {
            return const Center(child: Text('No news articles yet.'));
          }
          return ListView.separated(
            itemCount: _items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final item = _items[i];
              return _HealthContentAdminTile(
                title: item.title,
                imageUrl: item.imageUrl,
                isPublished: item.isPublished,
                publishedAt: item.publishedAt,
                expiresAt: item.expiresAt,
                onEdit: () => _openEditor(item),
                onDelete: () => _delete(item),
              );
            },
          );
        },
      ),
    );
  }
}

class _HealthContentEditorDialog extends StatefulWidget {
  const _HealthContentEditorDialog({
    required this.title,
    required this.initialTitle,
    required this.initialBody,
    required this.initialImageUrl,
    required this.initialPublished,
    this.initialPublishedAt,
    this.initialExpiresAt,
  });

  final String title;
  final String initialTitle;
  final String initialBody;
  final String initialImageUrl;
  final bool initialPublished;
  final DateTime? initialPublishedAt;
  final DateTime? initialExpiresAt;

  @override
  State<_HealthContentEditorDialog> createState() =>
      _HealthContentEditorDialogState();
}

class _HealthContentEditorDialogState
    extends State<_HealthContentEditorDialog> {
  final _service = HealthContentService();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  late final TextEditingController _imageCtrl;
  late bool _published;
  DateTime? _publishedAt;
  DateTime? _expiresAt;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialTitle);
    _bodyCtrl = TextEditingController(text: widget.initialBody);
    _imageCtrl = TextEditingController(text: widget.initialImageUrl);
    _published = widget.initialPublished;
    _publishedAt = widget.initialPublishedAt;
    _expiresAt = widget.initialExpiresAt;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _imageCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool published}) async {
    final initial = published
        ? (_publishedAt ?? DateTime.now())
        : (_expiresAt ?? DateTime.now().add(const Duration(days: 30)));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (published) {
        _publishedAt = picked;
      } else {
        _expiresAt = picked;
      }
    });
  }

  Future<void> _uploadImage() async {
    final picked = await pickClinicalImage();
    if (picked == null || !mounted) return;
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final url = await _service.uploadImage(picked);
      if (!mounted) return;
      _imageCtrl.text = url;
      setState(() => _uploading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error = 'Image upload failed. Use a JPG, PNG, WebP, or GIF.';
      });
    }
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    final image = _imageCtrl.text.trim();
    if (title.isEmpty && body.isEmpty && image.isEmpty) {
      setState(() {
        _error = 'Add an image, a title, or a body.';
      });
      return;
    }
    if (image.isNotEmpty && !_isUsableImageRef(image)) {
      setState(() {
        _error = 'Upload an image or paste a full http(s) URL.';
      });
      return;
    }
    Navigator.pop(
      context,
      HealthContentWritePayload(
        title: title,
        body: body,
        imageUrl: image.isEmpty ? null : image,
        publishedAt: _publishedAt,
        expiresAt: _expiresAt,
        isPublished: _published,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewUrl = resolveStaffMediaUrl(_imageCtrl.text);
    final width = MediaQuery.sizeOf(context).width;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: width > 640 ? 520 : width - 80,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'An infographic can stand alone. Title and body are optional when you add an image.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (previewUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ColoredBox(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Image.network(
                        previewUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Center(
                          child: Text('Could not preview this image'),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _uploading ? null : _uploadImage,
                      icon: _uploading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.upload_outlined),
                      label: Text(_uploading ? 'Uploading…' : 'Upload image'),
                    ),
                  ),
                  if (_imageCtrl.text.trim().isNotEmpty)
                    IconButton(
                      tooltip: 'Remove image',
                      onPressed: _uploading
                          ? null
                          : () {
                              _imageCtrl.clear();
                              setState(() => _error = null);
                            },
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _imageCtrl,
                onChanged: (_) => setState(() => _error = null),
                decoration: const InputDecoration(
                  labelText: 'Or paste an image URL',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Title (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _bodyCtrl,
                minLines: 3,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Body (optional)',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Published'),
                value: _published,
                onChanged: (v) => setState(() => _published = v),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Published at'),
                subtitle: Text(
                  _publishedAt == null
                      ? 'Not set'
                      : DateFormatter.shortDate(_publishedAt!),
                ),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: () => _pickDate(published: true),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Expires at'),
                subtitle: Text(
                  _expiresAt == null
                      ? 'Not set'
                      : DateFormatter.shortDate(_expiresAt!),
                ),
                trailing: const Icon(Icons.event_busy_outlined),
                onTap: () => _pickDate(published: false),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _uploading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _uploading ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

String _healthContentLabel(String title) {
  final trimmed = title.trim();
  return trimmed.isEmpty ? 'Infographic' : trimmed;
}

bool _isUsableImageRef(String value) {
  if (value.startsWith('/uploads/health-content/')) return true;
  final uri = Uri.tryParse(value);
  return uri != null &&
      (uri.isScheme('http') || uri.isScheme('https')) &&
      uri.host.isNotEmpty;
}

String? resolveStaffMediaUrl(String? url) {
  if (url == null) return null;
  final trimmed = url.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  final base = ApiService().apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
  if (base.isEmpty) return trimmed;
  if (trimmed.startsWith('/')) return '$base$trimmed';
  return '$base/$trimmed';
}

class _HealthContentAdminTile extends StatelessWidget {
  const _HealthContentAdminTile({
    required this.title,
    required this.imageUrl,
    required this.isPublished,
    required this.publishedAt,
    required this.expiresAt,
    required this.onEdit,
    required this.onDelete,
  });

  final String title;
  final String? imageUrl;
  final bool isPublished;
  final DateTime? publishedAt;
  final DateTime? expiresAt;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final preview = resolveStaffMediaUrl(imageUrl);
    final expired = expiresAt != null && !expiresAt!.isAfter(DateTime.now());
    final theme = Theme.of(context);
    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 48,
          height: 48,
          child: preview == null
              ? ColoredBox(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: const Icon(Icons.article_outlined),
                )
              : Image.network(
                  preview,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => ColoredBox(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: const Icon(Icons.broken_image_outlined),
                  ),
                ),
        ),
      ),
      title: Text(_healthContentLabel(title)),
      subtitle: Text(
        [
          isPublished ? 'Published' : 'Draft',
          if (expired) 'Expired',
          if (title.trim().isEmpty) 'Image only',
          if (publishedAt != null) DateFormatter.shortDate(publishedAt!),
        ].join(' · '),
      ),
      trailing: Wrap(
        children: [
          IconButton(
            tooltip: 'Edit',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      onTap: onEdit,
    );
  }
}
