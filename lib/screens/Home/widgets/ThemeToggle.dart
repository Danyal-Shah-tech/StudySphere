import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:study_sphere_1/providers/User/ThemeProvider.dart';

class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Theme'),
      ),
      body: Column(
        children: [
          RadioListTile<bool>(
            title: const Text('Light'),
            value: false,
            groupValue: themeProvider.isDarkMode,
            onChanged: (bool? value) {
              if (value == false) {
                themeProvider.setDarkMode(false);
              }
            },
            secondary: const Icon(Icons.light_mode),
          ),
          RadioListTile<bool>(
            title: const Text('Dark'),
            value: true,
            groupValue: themeProvider.isDarkMode,
            onChanged: (bool? value) {
              if (value == true) {
                themeProvider.setDarkMode(true);
              }
            },
            secondary: const Icon(Icons.dark_mode),
          ),
        ],
      ),
    );
  }
}




// import 'package:flutter/material.dart';
// import 'package:study_sphere_1/utils/ThemeProvider.dart' show ThemeProvider;
// import 'package:provider/provider.dart';


// class ThemeToggle extends StatelessWidget {
//   const ThemeToggle({super.key});

//   @override
//   Widget build(BuildContext context) {
//     final themeProvider = Provider.of<ThemeProvider>(context);

//     return ListTile(
//       leading: const Icon(Icons.color_lens),
//       title: const Text('Theme'),
//       trailing: DropdownButton<bool>(
//         value: themeProvider.isDarkMode,
//         items: const [
//           DropdownMenuItem(
//             value: false,
//             child: Text('Light'),
//           ),
//           DropdownMenuItem(
//             value: true,
//             child: Text('Dark'),
//           ),
//         ],
//         onChanged: (bool? value) {
//           if (value != null) {
//             themeProvider.setDarkMode(value);
//           }
//         },
//       ),
//     );
//   }
// }

