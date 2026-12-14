import 'package:exif_reader/exif_reader.dart';
import 'package:exifframe/services/exif_service.dart';
import 'package:flutter_test/flutter_test.dart';

IfdTag _ascii(String printable) =>
    IfdTag(tag: 0, tagType: 'ASCII', printable: printable, values: IfdNone());

IfdTag _rationals(List<Ratio> ratios) => IfdTag(
  tag: 0,
  tagType: 'RATIONAL',
  printable: ratios.join(', '),
  values: IfdRatios(ratios),
);

void main() {
  const mapper = ExifMapper();

  test('maps camera, lens, exposure and date from real tag names', () {
    final exif = mapper.map({
      'Image Make': _ascii('SONY'),
      'Image Model': _ascii('ILCE-7M3'),
      'EXIF LensModel': _ascii('FE 35mm F1.8'),
      'EXIF FocalLength': _rationals([Ratio(35, 1)]),
      'EXIF FNumber': _rationals([Ratio(18, 10)]),
      'EXIF ExposureTime': _rationals([Ratio(1, 250)]),
      'EXIF ISOSpeedRatings': IfdTag(
        tag: 0x8827,
        tagType: 'SHORT',
        printable: '400',
        values: IfdInts([400]),
      ),
      'EXIF DateTimeOriginal': _ascii('2026:12:08 16:42:07'),
    });

    expect(exif.cameraName, 'Sony A7 III');
    expect(exif.lens, 'FE 35mm F1.8');
    expect(exif.focalLength, '35mm');
    expect(exif.aperture, 'f/1.8');
    expect(exif.shutterSpeed, '1/250');
    expect(exif.iso, '400');
    expect(exif.captionDate, '8 December 2026 · 16:42');
    expect(exif.detailsLine, contains('Sony A7 III'));
    expect(exif.detailsLine, contains('ISO 400'));
  });

  test('does not repeat the make when the model already has it', () {
    final exif = mapper.map({
      'Image Make': _ascii('Canon'),
      'Image Model': _ascii('Canon EOS R5'),
    });

    expect(exif.cameraName, 'Canon EOS R5');
  });

  test('reads GPS degrees, minutes and seconds', () {
    final exif = mapper.map({
      'GPS GPSLatitude': _rationals([Ratio(35, 1), Ratio(41, 1), Ratio(26, 1)]),
      'GPS GPSLatitudeRef': _ascii('N'),
      'GPS GPSLongitude': _rationals([
        Ratio(139, 1),
        Ratio(46, 1),
        Ratio(2, 1),
      ]),
      'GPS GPSLongitudeRef': _ascii('E'),
    });

    expect(exif.latitude, closeTo(35.6905, 0.0001));
    expect(exif.longitude, closeTo(139.7672, 0.0001));
    expect(exif.hasGps, isTrue);
  });

  test('reads GPS when a minute or second divides by zero', () {
    final exif = mapper.map({
      'GPS GPSLatitude': _rationals([Ratio(35, 1), Ratio(41, 1), Ratio(0, 0)]),
      'GPS GPSLatitudeRef': _ascii('N'),
      'GPS GPSLongitude': _rationals([
        Ratio(139, 1),
        Ratio(46, 1),
        Ratio(2, 1),
      ]),
      'GPS GPSLongitudeRef': _ascii('E'),
    });

    expect(exif.hasGps, isTrue);
    expect(exif.latitude, closeTo(35 + 41 / 60, 0.0001));
    expect(exif.longitude, closeTo(139.7672, 0.0001));
  });

  test('ignores a GPS tag that is not a number', () {
    final exif = mapper.map({
      'GPS GPSLatitude': _ascii('NaN, 0, 0'),
      'GPS GPSLatitudeRef': _ascii('N'),
      'GPS GPSLongitude': _ascii('NaN, 0, 0'),
      'GPS GPSLongitudeRef': _ascii('E'),
    });

    expect(exif.latitude, isNull);
    expect(exif.longitude, isNull);
    expect(exif.hasGps, isFalse);
    expect(exif.coordinatesLabel, isNull);
  });

  test('handles an empty tag map', () {
    final exif = mapper.map({});

    expect(exif.hasMetadata, isFalse);
    expect(exif.detailsLine, isEmpty);
    expect(exif.captionDate, isNull);
  });
}
