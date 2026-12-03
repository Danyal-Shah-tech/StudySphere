import 'package:flutter/material.dart';
import 'package:study_sphere_1/utils/AppConstants.dart';

class SummaryInputCard extends StatelessWidget {
  final TextEditingController controller;
  final String? fileName;
  final String? fileContent;
  final VoidCallback onPickFile;
  final VoidCallback onRemoveFile;
  const SummaryInputCard({
    super.key,
    required this.controller,
    required this.fileName,
    required this.fileContent,
    required this.onPickFile,
    required this.onRemoveFile,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.input, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Input Content',
                    style: AppTextStyles.heading(
                      context,
                    ).copyWith(fontSize: 16),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Paste or upload your content to summarize',
                style: AppTextStyles.subtitle(context),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onPickFile,
                      icon: Icon(Icons.upload_file, color: AppColors.primary),
                      label:
                          fileName == null
                              ? Text(
                                'Upload document',
                                style: AppTextStyles.subtitle(context).copyWith(
                                  color:
                                      Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? AppColors.primary
                                          : null,
                                ),
                              )
                              : Text(
                                fileName!,
                                style: AppTextStyles.subtitle(context).copyWith(
                                  color:
                                      Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? AppColors.primary
                                          : null,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            Theme.of(context).brightness == Brightness.dark
                                ? AppColors.darkInputBackground
                                : AppColors.muted,
                        foregroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: AppColors.primary),
                        ),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  if (fileName != null)
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.red),
                      tooltip: 'Remove file',
                      onPressed: onRemoveFile,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'or',
                  style: AppTextStyles.subtitle(context).copyWith(fontSize: 15),
                ),
              ),
              const SizedBox(height: 12),
              if (fileContent == null || fileContent!.isEmpty)
                TextField(
                  controller: controller,
                  maxLines: 4,
                  style: AppTextStyles.input(context).copyWith(
                    color:
                        Theme.of(context).brightness == Brightness.dark
                            ? AppColors.primary
                            : null,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Paste your text content here...',
                    hintStyle: AppTextStyles.subtitle(context).copyWith(
                      color:
                          Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkMutedForeground
                              : AppColors.subtitle,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    fillColor:
                        Theme.of(context).brightness == Brightness.dark
                            ? AppColors.darkInputBackground
                            : AppColors.muted,
                    filled: true,
                  ),
                ),
              if (fileContent == null || fileContent!.isEmpty)
                const SizedBox(height: 6),
              if (fileContent == null || fileContent!.isEmpty)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${controller.text.length}/5000 characters',
                      style: AppTextStyles.subtitle(
                        context,
                      ).copyWith(fontSize: 12),
                    ),
                    Text(
                      '${controller.text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length} words',
                      style: AppTextStyles.subtitle(
                        context,
                      ).copyWith(fontSize: 12),
                    ),
                  ],
                ),
              if (fileContent != null && fileContent!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(Icons.insert_drive_file, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          fileName ?? '',
                          style: AppTextStyles.subtitle(
                            context,
                          ).copyWith(fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        tooltip: 'Remove file',
                        onPressed: onRemoveFile,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

