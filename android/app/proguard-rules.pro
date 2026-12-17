# AGP 9 runs R8 in strict full mode: `-keep class X` no longer keeps X's default
# constructor. Room instantiates generated databases reflectively through that
# constructor, so WorkManager's WorkDatabase_Impl was stripped and the app crashed
# at startup (NoSuchMethodException: androidx.work.impl.WorkDatabase_Impl.<init>).
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}
