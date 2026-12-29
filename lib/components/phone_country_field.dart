import 'package:flutter/material.dart';

class PhoneCountry {
  const PhoneCountry(this.code, this.name, this.dialCode, this.flag);

  final String code;
  final String name;
  final String dialCode;
  final String flag;
}

const phoneCountries = <PhoneCountry>[
  PhoneCountry('CM', 'Cameroun', '237', '🇨🇲'),
];

class PhoneCountrySelector extends StatelessWidget {
  const PhoneCountrySelector({
    required this.selectedCountryCode,
    required this.onChanged,
    super.key,
  });

  final String selectedCountryCode;
  final ValueChanged<PhoneCountry> onChanged;

  @override
  Widget build(BuildContext context) {
    final selectedCountry = phoneCountries.firstWhere(
      (country) => country.code == selectedCountryCode,
      orElse: () => phoneCountries.first,
    );

    return SizedBox(
      width: 136,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<PhoneCountry>(
          value: selectedCountry,
          isExpanded: false,
          iconSize: 18,
          icon: const Icon(Icons.arrow_drop_down, size: 18),
          selectedItemBuilder: (context) => phoneCountries
              .map(
                (country) => Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${country.flag} +${country.dialCode}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          items: phoneCountries
              .map(
                (country) => DropdownMenuItem(
                  value: country,
                  child: Text(
                    '${country.flag} ${country.name} (+${country.dialCode})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: (country) {
            if (country != null) onChanged(country);
          },
        ),
      ),
    );
  }
}

String phoneNumberForApi(String nationalNumber, String countryCode) {
  final country = phoneCountries.firstWhere(
    (item) => item.code == countryCode,
    orElse: () => phoneCountries.first,
  );
  final trimmed = nationalNumber.trim();
  final digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (trimmed.startsWith('+')) return '+$digits';
  if (digits.startsWith(country.dialCode) &&
      digits.length > country.dialCode.length + 6) {
    return '+$digits';
  }
  return '+${country.dialCode}$digits';
}
