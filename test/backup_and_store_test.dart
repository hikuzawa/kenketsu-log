import 'package:flutter_test/flutter_test.dart';
import 'package:kenketsu_log/models/donation_record.dart';
import 'package:kenketsu_log/services/donation_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('DonationStore persists, exports JSON/CSV, and restores accurately', () async {
    SharedPreferences.setMockInitialValues({});
    final store = DonationStore(enablePlatformSideEffects: false);
    await store.init();

    await store.updateProfile(
      const UserProfile(
        gender: DonorGender.female,
        ageGroup: '20代',
        prefectureCode: '27',
        pastOffset: PastDonationOffset(whole400: 3, plasma: 1),
      ),
    );
    await store.addRecord(
      const DonationRecord(
        id: 'r1',
        type: DonationType.whole400,
        dateIso: '2026-12-01',
        prefectureCode: '27',
        roomName: '西梅田献血ルーム',
        note: 'アイスが美味しかった',
        createdAtIso: '2026-12-01T10:00:00Z',
      ),
    );
    await store.addRecord(
      const DonationRecord(
        id: 'r2',
        type: DonationType.platelet,
        dateIso: '2026-12-20',
        prefectureCode: '13',
        roomName: '新宿西口献血ルーム',
        note: '',
        createdAtIso: '2026-12-20T12:00:00Z',
      ),
    );

    final jsonBackup = store.exportBackupJson();
    final csvBackup = store.exportRecordsCsv();
    expect(csvBackup, contains('西梅田献血ルーム'));

    // Fresh store restores full JSON backup including profile & pastOffset
    SharedPreferences.setMockInitialValues({});
    final restored = DonationStore(enablePlatformSideEffects: false);
    await restored.init();
    final countJson = await restored.importBackupText(jsonBackup);
    expect(countJson, 2);
    expect(restored.profile.gender, DonorGender.female);
    expect(restored.profile.prefectureCode, '27');
    expect(restored.profile.pastOffset.whole400, 3);
    expect(restored.impact.totalCount, 6);

    // Fresh store also restores CSV backup
    SharedPreferences.setMockInitialValues({});
    final restoredCsv = DonationStore(enablePlatformSideEffects: false);
    await restoredCsv.init();
    final countCsv = await restoredCsv.importBackupText(csvBackup);
    expect(countCsv, 2);
    expect(restoredCsv.records.first.roomName, '新宿西口献血ルーム');
  });
}
