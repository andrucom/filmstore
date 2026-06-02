import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:filmstore/database/movie_database.dart';
import 'package:filmstore/models/movie.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

class AddEditScreen extends StatefulWidget {
  final Movie? movie;
  const AddEditScreen({super.key, this.movie});

  @override
  State<AddEditScreen> createState() => _AddEditScreenState();
}

class _AddEditScreenState extends State<AddEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _yearController = TextEditingController();
  final _genreController = TextEditingController();
  String? _imagePath;
  bool _isLoading = false;

  final List<String> _genres = [
    'Боевик',
    'Драма',
    'Комедия',
    'Фантастика',
    'Ужасы',
    'Мелодрама',
    'Триллер',
    'Документальный',
    'Аниме',
    'Детский',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.movie != null) {
      _titleController.text = widget.movie!.title;
      _yearController.text = widget.movie!.year.toString();
      _genreController.text = widget.movie!.genre;
      _imagePath = widget.movie!.imagePath;
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    
    if (pickedFile != null) {
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = DateTime.now().millisecondsSinceEpoch.toString();
      final savedPath = path.join(appDir.path, '$fileName.jpg');
      
      final File savedImage = await File(pickedFile.path).copy(savedPath);
      setState(() {
        _imagePath = savedImage.path;
      });
    }
  }

  Future<void> _saveMovie() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      
      final movie = Movie(
        id: widget.movie?.id,
        title: _titleController.text.trim(),
        year: int.parse(_yearController.text.trim()),
        genre: _genreController.text.trim(),
        imagePath: _imagePath,
      );
      
      if (widget.movie == null) {
        await MovieDatabase.instance.createMovie(movie);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Фильм успешно добавлен')),
          );
        }
      } else {
        await MovieDatabase.instance.updateMovie(movie);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Информация о фильме обновлена')),
          );
        }
      }
      
      setState(() => _isLoading = false);
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.movie == null ? 'Добавить фильм' : 'Редактировать фильм'),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  // Изображение
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey[400]!),
                      ),
                      child: _imagePath != null && File(_imagePath!).existsSync()
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(_imagePath!),
                                fit: BoxFit.cover,
                                width: double.infinity,
                              ),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate,
                                    size: 48, color: Colors.grey[600]),
                                const SizedBox(height: 8),
                                Text(
                                  'Нажмите, чтобы добавить изображение',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Название
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Название фильма',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.movie),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Введите название фильма';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Год
                  TextFormField(
                    controller: _yearController,
                    decoration: const InputDecoration(
                      labelText: 'Год выпуска',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Введите год выпуска';
                      }
                      final year = int.tryParse(value);
                      if (year == null || year < 1888 || year > 2026) {
                        return 'Введите корректный год (1888-2026)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Жанр
                  Autocomplete<String>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text.isEmpty) {
                        return const Iterable<String>.empty();
                      }
                      return _genres.where((genre) => genre
                          .toLowerCase()
                          .contains(textEditingValue.text.toLowerCase()));
                    },
                    onSelected: (String selection) {
                      _genreController.text = selection;
                    },
                    fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                      _genreController.addListener(() {
                        controller.value = controller.value.copyWith(text: _genreController.text);
                      });
                      return TextFormField(
                        controller: _genreController,
                        focusNode: focusNode,
                        decoration: const InputDecoration(
                          labelText: 'Жанр',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.theaters),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Выберите жанр';
                          }
                          return null;
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  
                  // Кнопка сохранения
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveMovie,
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        widget.movie == null ? 'Добавить фильм' : 'Сохранить изменения',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}