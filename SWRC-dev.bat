@echo off

REM ---------------------------------------------------------------------
REM  Turns off the display of each command, so only our own messages show.
REM ---------------------------------------------------------------------


REM  Delayed expansion is OFF here so that a exclamation mark inside a
REM  file path (for example the Desktop path) is not damaged.
setlocal disabledelayedexpansion



REM ---------------------------------------------------------------------
REM  START SCREEN: title banner and creator
REM ---------------------------------------------------------------------
echo ==========================================================
echo        Simple Windows Registry Cleaner (SWRC)
echo ==========================================================
echo   Made by Stjepan


REM  Remember the full path of this batch file. The PowerShell part at the
REM  bottom of this file reads this path to load its own code.
set "SWRC_SELF=%~f0"


REM  Show an empty line and a message that the permission check is running.
echo. 
echo Checking for permission . . .



REM ---------------------------------------------------------------------
REM  ADMIN CHECK
REM  fltmc only works with administrator rights and does not depend on
REM  any optional Windows service. If it fails, you or (we) are not admin.
REM ---------------------------------------------------------------------
fltmc >nul 2>&1


REM  A result code other than 0 means the check failed. The error text is
REM  shown, the program waits for a key and ends with exit code 1.
if %errorlevel% neq 0 (
    echo   Error: Access denied. This program must be run as administrator.
    echo   Exit and right click this application -^> Run as administrator -^> Yes.
    echo   If you are using windows 11 you need to select more options before
    echo   you can click run as adminisrator.
    echo. 
    echo. 
    echo   Press any key to exit . . .
    pause >nul
    exit /b 1
)


REM  The check passed: tell the user and wait for a key to start.
echo   Administrator rights granted.
echo.
echo.
echo   Press any key to start . . .
pause >nul


REM  The user pressed a key: show at once that the program is working.
REM  The next step starts PowerShell, which can take a few seconds and
REM  would otherwise look like a frozen window.
echo.
echo.
echo   Starting, please wait . . .
echo.



REM ---------------------------------------------------------------------
REM  BACKUP FOLDER
REM  Ask PowerShell for the real path of the user's Desktop (it is correct
REM  even when the Desktop was moved to another drive or to OneDrive).
REM ---------------------------------------------------------------------
set "DESKTOP="


REM  Run PowerShell and keep the text it prints (the Desktop path).
for /f "delims=" %%a in ('powershell -NoProfile -Command "[Environment]::GetFolderPath('Desktop')"') do set "DESKTOP=%%a"


REM  If the Desktop path could not be found, stop with an error message.
if "%DESKTOP%"=="" goto :backupfailed


REM  The backup, the log file and the review file are saved in a folder
REM  called Registry backup on the Desktop.
set "BKDIR=%DESKTOP%\Registry backup"
if not exist "%BKDIR%" mkdir "%BKDIR%" >nul 2>&1


REM  If the folder still does not exist, nothing can be backed up, so stop.
if not exist "%BKDIR%" goto :backupfailed


REM  Delayed expansion is turned ON from here, because the keyword
REM  variable must be read inside the same line where it was typed.
setlocal enabledelayedexpansion



REM ---------------------------------------------------------------------
REM  STEP 1 OF 2: ask for the keyword
REM ---------------------------------------------------------------------
:askkeyword


REM  Clear the screen and print the title banner.
call :header


REM  Explain to the user what the keyword does.
echo   STEP 1 of 2 - Choose the word to be searched in the registry.
echo.
echo.
echo   Every registry folder and value whose NAME or DATA
echo   contains this keyword will be deleted.
echo   The search is not case-sensitive.
echo.
echo   When the search is finished you get a list of everything that
echo   was found, and you can choose what to keep before deleting.
echo.
echo   For your safety the keyword must have at least 3 characters.
echo.
echo.


REM  Clear any old keyword, then let the user type a new one.
set "KW="
set /p "KW=  Enter keyword: "
echo.


REM  Nothing typed: ask again.
if not defined KW (
    echo   You did not enter anything. Please try again.
    echo.
    pause
    goto :askkeyword
)


REM  Keyword check done by PowerShell, because a double quote in the
REM  keyword would break the batch syntax. Result is the exit code:
REM  2 = contains a double quote, 1 = shorter than 3 characters, 0 = OK.
powershell -NoProfile -Command "if ($env:KW.Contains([string][char]34)) { exit 2 }; if ($env:KW.Length -lt 3) { exit 1 }; exit 0"


REM  The code 2 must be tested first, because errorlevel 1 also matches 2.
if errorlevel 2 (
    echo   The keyword must not contain a double quote. Please try again.
    echo.
    pause
    goto :askkeyword
)


REM  Code 1: the keyword is too short.
if errorlevel 1 (
    echo   The keyword is too short. Please use at least 3 characters.
    echo.
    pause
    goto :askkeyword
)



REM ---------------------------------------------------------------------
REM  STEP 2 OF 2: warning and confirmation
REM ---------------------------------------------------------------------


REM  Clear the screen and print the title banner.
call :header


REM  The warning text. The keyword and the folder are shown to the user.
echo   STEP 2 of 2 - WARNING
echo.
echo.
echo   Keyword: [!KW!]
echo.
echo   This will PERMANENTLY DELETE everything in the registry
echo   that mentions this keyword and that you did not remove
echo   from the review list. This can cause:
echo.
echo     - Programs that stop working or no longer start
echo     - Lost settings, licences and file associations
echo     - Windows features or drivers that stop working
echo     - In the worst case, a system that no longer boots.
echo.
echo   RECOMMENDED: create a System Restore point before you continue.
echo   Press Win + R, type SystemPropertiesProtection and click Create.
echo.
echo   Everything that is deleted is saved before it is deleted here:
echo   !BKDIR!
echo   A log file is saved in the same folder.
echo   (To restore, double-click the .reg file and confirm.)
echo.
echo.


REM  The user must type the word Yes. Any other answer cancels.
set "CONFIRM="
set /p "CONFIRM=  Type Yes to agree and continue (anything else cancels): "
echo.


REM  Any answer except Yes (in any letter case) ends the program.
REM  Nothing has been changed at this point.
if /i not "!CONFIRM!"=="Yes" (
    echo   Cancelled. Nothing was deleted.
    echo.
    echo.
    echo   Press any key to exit . . .
    pause >nul
    exit /b 0
)



REM ---------------------------------------------------------------------
REM  CLEANING SCREEN
REM  Only static text is shown here. The percentage counters and the
REM  review questions are printed by the PowerShell part below.
REM ---------------------------------------------------------------------


REM  Clear the screen and print the title banner.
call :header


REM  The information shown while the engine works.
echo   Scanning in progress - keyword: [!KW!]
echo.
echo   This may take a long time. Please do not close this window.
echo   Skipped items are listed with their reason in the log file.
echo.
echo   When the search is finished, a review file opens in Notepad.
echo   There you choose what to keep. Nothing is deleted before that.
echo.
echo   REMINDER: while it is scanning or deleting, do not click inside
echo   this window.
echo   A click FREEZES the process until you press best: "Esc" to continue.
echo   To come back to this window from Notepad use best: Alt + Tab.
echo.
echo   Starting, please wait . . .
echo.


REM  Hand the keyword and the backup folder to PowerShell through
REM  environment variables. This is safe against code injection.
set "SWRC_KW=!KW!"
set "SWRC_BKDIR=!BKDIR!"


REM  Run the "search-and-delete" engine. Exit code 3 means that too many
REM  matches were found, any other code above 0 means an error.
call :clean


REM  Code 3: too many matches, ask for a new keyword.
if errorlevel 3 goto :toomany


REM  Code 1 or 2: the engine stopped with an error.
if errorlevel 1 goto :cleanfailed



REM ---------------------------------------------------------------------
REM  FINAL SCREEN
REM ---------------------------------------------------------------------
echo.
echo ==========================================================
echo   Done
echo ==========================================================
echo.
echo   Your backup and log file are located here:
echo   !BKDIR!
echo.
echo   SWRC by Stjepan
echo.
echo.
echo   Press any key to exit . . .


REM  Throws away every key that was pressed while the program was working,
REM  so the pause below really waits for a NEW key press.
powershell -NoProfile -Command "while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }"


REM  Wait for a key, then end the program with exit code 0 (success).
pause >nul
exit /b 0



REM ---------------------------------------------------------------------
REM  SUBROUTINES
REM  Small blocks of code that are started with the call command.
REM ---------------------------------------------------------------------


REM  :header - clears the screen and prints the title banner.
:header
cls
echo.
echo ==========================================================
echo        Simple Windows Registry Cleaner (SWRC)
echo ==========================================================
echo.


REM  Go back to the place where the subroutine was called.
exit /b


REM  :clean - starts PowerShell, which reads the part of this file below
REM  the start marker line and runs it. The marker is written in two
REM  pieces in the command so the command itself does not contain it.
REM  The exit code of PowerShell is passed back to the caller.
:clean
powershell -NoProfile -ExecutionPolicy Bypass -Command "$c = (Get-Content -LiteralPath $env:SWRC_SELF -Raw) -split ('#PS_'+'START'); iex $c[1]"
exit /b %errorlevel%


REM  :toomany - shown when the keyword matched more than 20000 items.
REM  Nothing has been deleted at this point. The user chooses a new keyword.
:toomany
echo.
echo   Too many matches were found for the keyword [!KW!].
echo   Nothing was deleted. Please use a longer, more specific keyword.
echo.
echo.
echo   Press any key to choose another keyword . . .


REM  Throws away keys pressed during the run, so the pause below waits.
powershell -NoProfile -Command "while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }"


REM  Wait for a key, then jump back to the keyword question.
pause >nul
goto :askkeyword


REM  :cleanfailed - shown when the engine stopped with an error.
:cleanfailed
echo.
echo   Error: The cleaning could not be completed.
echo   Some items may already have been deleted. Your backup and log
echo   file are located here:
echo   !BKDIR!
echo.
echo.
echo   Press any key to exit . . .


REM  Throws away keys pressed during the run, so the pause below waits.
powershell -NoProfile -Command "while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }"


REM  Wait for a key, then end the program with exit code 1 (error).
pause >nul
exit /b 1


REM  :backupfailed - shown when the backup folder could not be created.
REM  Nothing has been deleted at this point.
:backupfailed
echo.
echo   Error: The backup folder could not be created. Nothing was deleted.
echo.
echo.
echo   Press any key to exit . . .


REM  Throws away keys pressed earlier, so the pause below waits.
powershell -NoProfile -Command "while ([Console]::KeyAvailable) { [void][Console]::ReadKey($true) }"


REM  Wait for a key, then end the program with exit code 1 (error).
pause >nul
exit /b 1



REM ---------------------------------------------------------------------
REM  Nothing below this line is run by the batch file.
REM  It is the "search-and-delete" engine, run through PowerShell.
REM ---------------------------------------------------------------------
#PS_START

# Stop at the first error so the catch block below can report it.
$ErrorActionPreference = 'Stop'


# The engine is written in C# and kept in this text block. It is compiled
# in memory by Add-Type further down. C# is used because it is much faster
# than PowerShell when thousands of registry folders must be walked through.
$src = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using Microsoft.Win32;
using Microsoft.Win32.SafeHandles;

public class SwrcEngine
{
    // Windows function that reads a value together with its exact type
    // and raw bytes. Needed so the backup is a perfect copy of every value.
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, EntryPoint = "RegQueryValueExW")]
    static extern int RegQueryValueEx(SafeRegistryHandle hKey, string lpValueName, IntPtr lpReserved, out int lpType, byte[] lpData, ref int lpcbData);


    // The five main registry branches (hives) that are searched.
    static readonly string[] Hives = new string[] { "HKEY_LOCAL_MACHINE", "HKEY_CURRENT_USER", "HKEY_CLASSES_ROOT", "HKEY_USERS", "HKEY_CURRENT_CONFIG" };


    // If more than this many matches are found, the search is stopped and
    // the user must choose a longer keyword (a huge list cannot be reviewed).
    const int MaxItems = 20000;


    // One found item (a folder or a value) in the review list.
    // The number Id is how the program finds the item again after the user
    // has edited the review file, so the text of the line is never trusted.
    class Item
    {
        public int Id;          // number shown in the review file, starts at 1
        public bool IsKey;      // true = folder, false = value
        public string KeyPath;  // full path of the folder (for a value: the folder it is in)
        public string Name;     // value name (empty for folders)
        public string SortKey;  // text used to sort the list
        public string Info;     // second line shown in the review file
        public bool Delete;     // true = the line still starts with [DELETE]
        public bool InFolder;   // true = not marked, but inside a folder that is marked [DELETE]
        public string Damage;   // reason text if the start of the line was damaged
        public string Note;     // extra note, for example "line removed"
    }


    // A line of the review file looks like:  [DELETE] #00001 FOLDER : path
    // This pattern finds the text before the number (pre), the number (id)
    // and the word FOLDER or VALUE (kind).
    static readonly Regex IdLine = new Regex(@"^(?<pre>.*?)#(?<id>\d{5}) (?<kind>FOLDER|VALUE)\s*:");


    string kw;      // the keyword typed by the user
    string dir;     // folder where backup, log and review file are saved
    string stamp;   // date and time used in the file names
    List<string> keyHits = new List<string>();        // folders whose name contains the keyword
    List<string[]> valueHits = new List<string[]>();  // values (folder path, value name) that match
    List<Item> items = new List<Item>();              // all found items, as shown in the review file
    string reviewFile;  // full path of the review file
    bool tooMany;       // set while scanning when the limit MaxItems is passed
    int unknownLines;   // lines in the review file with a number that does not exist
    long counted;   // number of files counted so far (live counter on the screen)
    long total;     // total number of folders to scan (used for the percentage)
    long done;      // number of folders scanned so far
    int lastPct;    // last percentage printed (avoids printing the same number twice)
    StreamWriter log;   // the log file
    StreamWriter bak;   // the .reg backup file


    // Counters shown at the end of the run.
    public int KeysDeleted;     // folders deleted
    public int ValuesDeleted;   // values deleted
    public int Skipped;         // items that were skipped
    public int KeptByUser;      // items the user chose to keep
    public bool TooMany;        // true when the search was stopped (too many matches)


    // Stores the settings given by the PowerShell part.
    public SwrcEngine(string keyword, string folder, string timestamp)
    {
        kw = keyword;
        dir = folder;
        stamp = timestamp;
    }


    // Converts a hive name into the real registry root object.
    static RegistryKey Base(string name)
    {
        switch (name)
        {
            case "HKEY_LOCAL_MACHINE": return Registry.LocalMachine;
            case "HKEY_CURRENT_USER": return Registry.CurrentUser;
            case "HKEY_CLASSES_ROOT": return Registry.ClassesRoot;
            case "HKEY_USERS": return Registry.Users;
            case "HKEY_CURRENT_CONFIG": return Registry.CurrentConfig;
        }


        // Unknown name: no registry root.
        return null;
    }


    // Current time as text, used at the start of every log line.
    static string Now()
    {
        return DateTime.Now.ToString("HH:mm:ss", CultureInfo.InvariantCulture);
    }


    // Turns an error into a short readable cause for the log file.
    static string Reason(Exception e)
    {
        // Access problems get one clear sentence.
        if (e is UnauthorizedAccessException || e is System.Security.SecurityException)
            return "Access denied (protected by the system)";


        // Other errors: the Windows message on one line.
        return e.Message.Replace("\r", " ").Replace("\n", " ");
    }


    // Builds the text of one log entry: the time in brackets, the tag
    // padded to 15 characters, and the text.
    static string Entry(string tag, string text)
    {
        return "[" + Now() + "] " + tag.PadRight(15) + ": " + text;
    }


    // Writes one entry to the log file, for example a deleted item.
    // An empty line follows every entry, so the log is easy to read.
    void Log(string tag, string text)
    {
        log.WriteLine(Entry(tag, text));
        log.WriteLine();
    }


    // Writes a skipped item and the reason to the log, and counts it.
    // The reason is written directly under the item, then an empty line.
    void Skip(string tag, string text, string reason)
    {
        Skipped++;
        log.WriteLine(Entry(tag, text));
        log.WriteLine(new string(' ', 11) + "Reason".PadRight(15) + ": " + reason);
        log.WriteLine();
    }


    // Prints the percentage on the screen. The carriage return makes the
    // number overwrite itself on the same line. It is only printed when
    // the number changes, to keep the screen calm.
    void Report(string label, long d, long t)
    {
        // Calculate the percentage (100 when there is nothing to do).
        int p = (t <= 0) ? 100 : (int)(d * 100 / t);


        // Never show more than 100 percent.
        if (p > 100) p = 100;


        // Print only when the number changed since the last time.
        if (p != lastPct)
        {
            lastPct = p;
            Console.Write("\r  " + label.PadRight(9) + ": " + p.ToString().PadLeft(3) + " %");
        }
    }


    // Prints the live counter of the counting phase, so the screen shows
    // movement from the first second.
    void PrintCount()
    {
        Console.Write("\r  Preparing : " + counted.ToString("N0", CultureInfo.InvariantCulture) + " files counted");
    }


    // Main procedure: opens the log, counts, scans, lets the user review
    // the list, deletes what is left, writes the summary.
    public void Run()
    {
        string backupFile = Path.Combine(dir, "Deleted_registry_backup_" + stamp + ".reg");
        string logFile = Path.Combine(dir, "Log_" + stamp + ".txt");
        reviewFile = Path.Combine(dir, "Review_" + stamp + ".txt");


        // The log is opened first, so it exists BEFORE anything is deleted.
        // The backup file is only created later, when something is deleted.
        log = new StreamWriter(logFile, false, Encoding.UTF8);

        try
        {
            // Every log line is saved at once, so the log survives a crash.
            log.AutoFlush = true;


            // Header of the log file.
            string line = "==========================================================";
            log.WriteLine(line);
            log.WriteLine("  Simple Windows Registry Cleaner (SWRC) - Log");
            log.WriteLine(line);
            log.WriteLine();
            log.WriteLine("  Date    : " + DateTime.Now.ToString("dd-MM-yyyy HH:mm:ss", CultureInfo.InvariantCulture));
            log.WriteLine();
            log.WriteLine("  Keyword : " + kw);
            log.WriteLine();
            log.WriteLine("  Backup  : " + backupFile);
            log.WriteLine();
            log.WriteLine(line);
            log.WriteLine();
            log.WriteLine();


            // Phase 1: count all folders first, so a real percentage is possible.
            // A live counter is shown while counting.
            counted = 0;
            total = 0;
            foreach (string h in Hives) total += CountKeys(Base(h), 0);
            PrintCount();
            Console.WriteLine();


            // Phase 2: scan every folder and remember what matches.
            done = 0;
            lastPct = -1;
            Report("Scanning", 0, total);
            foreach (string h in Hives) Scan(Base(h), h, 0);


            // Too many matches: stop here, nothing was changed.
            if (tooMany)
            {
                Console.WriteLine();
                log.WriteLine("  RESULT  : More than " + MaxItems + " matches were found, the search was stopped.");
                log.WriteLine();
                log.WriteLine("            Nothing was deleted. A longer, more specific keyword is needed.");
                log.WriteLine();
                TooMany = true;
                return;
            }


            // Show 100 percent at the end of the scan.
            lastPct = -1;
            Report("Scanning", total, total);
            Console.WriteLine();


            // The scan result is written to the log BEFORE the review starts.
            log.WriteLine("  SCAN RESULT: " + keyHits.Count + " folders and " + valueHits.Count + " values were found.");
            log.WriteLine();
            log.WriteLine();
            Console.WriteLine("  Found " + keyHits.Count + " folders and " + valueHits.Count + " values.");


            // Nothing found: nothing to review or delete.
            if (keyHits.Count + valueHits.Count == 0)
            {
                Console.WriteLine("  Nothing was found. Nothing was deleted.");
                WriteFooter();
                return;
            }


            // Phase 3: build the numbered list and write the review file.
            BuildItems();
            WriteReview();
            log.WriteLine("  Review file : " + reviewFile);
            log.WriteLine();
            log.WriteLine("  Status      : waiting for the user to review the list");
            log.WriteLine();
            log.WriteLine();


            // Phase 4: the user edits the review file and confirms.
            ReviewLoop();


            // The choices of the user are written to the log.
            SaveChoicesToLog();


            // The review file is not needed any more, the log has all choices.
            try
            {
                File.Delete(reviewFile);
                log.WriteLine("  The review file was deleted.");
                log.WriteLine();
            }
            catch (Exception e1)
            {
                log.WriteLine("  The review file could not be deleted: " + Reason(e1));
                log.WriteLine();
            }


            // Only the items that still had [DELETE] are deleted from now on.
            keyHits.Clear();
            valueHits.Clear();
            foreach (Item it in items)
            {
                // Items that are kept or skipped are left out.
                if (!it.Delete) continue;


                // Folders and values are collected in their own lists.
                if (it.IsKey) keyHits.Add(it.KeyPath);
                else valueHits.Add(new string[] { it.KeyPath, it.Name });
            }


            // Heading for the deleting part of the log.
            log.WriteLine();
            log.WriteLine("----------------------------------------------------------");
            log.WriteLine("  DELETING");
            log.WriteLine("----------------------------------------------------------");
            log.WriteLine();


            // The backup is only created if there is something to delete.
            if (keyHits.Count + valueHits.Count > 0)
            {
                // The backup is Unicode because the .reg format requires it.
                bak = new StreamWriter(backupFile, false, Encoding.Unicode);


                // Required first line of every .reg file.
                bak.Write("Windows Registry Editor Version 5.00\r\n\r\n");
                bak.Flush();
            }


            // Phase 5: back up and delete everything that was chosen.
            Console.WriteLine();
            DeleteAll();


            // Footer of the log file with the totals.
            WriteFooter();
        }
        finally
        {
            // Always close the files, even after an error.
            if (bak != null) bak.Close();
            log.Close();
        }
    }


    // Writes the totals at the end of the log file.
    void WriteFooter()
    {
        string line = "==========================================================";
        log.WriteLine();
        log.WriteLine(line);
        log.WriteLine();
        log.WriteLine("  Folders deleted: " + KeysDeleted);
        log.WriteLine();
        log.WriteLine("  Values deleted : " + ValuesDeleted);
        log.WriteLine();
        log.WriteLine("  Kept by you    : " + KeptByUser);
        log.WriteLine();
        log.WriteLine("  Skipped        : " + Skipped);
        log.WriteLine();
        log.WriteLine(line);
    }


    // ---------------- counting and scanning ----------------

    // Counts a folder and everything below it. Unreadable folders are counted
    // as one so the total stays correct. Depth limit stops endless loops.
    // The live counter on the screen is updated every 2000 folders.
    long CountKeys(RegistryKey k, int depth)
    {
        // This folder itself counts as one.
        long n = 1;
        counted++;


        // Update the live counter on the screen every 2000 folders.
        if (counted % 2000 == 0) PrintCount();


        // Stop at a depth that no real registry reaches (protects from loops).
        if (depth > 400) return n;


        // Read the names of all sub folders. If this fails, count only this one.
        string[] names;
        try { names = k.GetSubKeyNames(); }
        catch { return n; }

        foreach (string s in names)
        {
            // Open the sub folder for reading. Errors are ignored here.
            RegistryKey c = null;
            try { c = k.OpenSubKey(s, false); }
            catch { }


            // Could not be opened: count it as one and go on.
            if (c == null) { n++; counted++; continue; }


            // Count everything inside it, and always close it afterwards.
            try { n += CountKeys(c, depth + 1); }
            finally { c.Close(); }
        }
        return n;
    }


    // Converts the data of a value into text so it can be searched.
    // Binary data is read both as Unicode and as ASCII text.
    static string DataToString(object d)
    {
        // No data: empty text.
        if (d == null) return "";


        // Binary data: read it as Unicode and as ASCII, and search both.
        byte[] b = d as byte[];
        if (b != null) return Encoding.Unicode.GetString(b) + " " + Encoding.ASCII.GetString(b);


        // A list of texts: join them with spaces.
        string[] a = d as string[];
        if (a != null) return string.Join(" ", a);


        // Text and numbers: the normal text form.
        return Convert.ToString(d);
    }


    // Scans one folder: checks all its values, then all its sub folders.
    // Nothing is deleted here, matches are only remembered.
    // If more than MaxItems matches are found, the scan stops at once.
    void Scan(RegistryKey k, string path, int depth)
    {
        // The limit was already reached: do nothing more.
        if (tooMany) return;


        // Count this folder as scanned and update the percentage.
        done++;
        Report("Scanning", done, total);


        // Check every value of this folder (name first, then data).
        string[] vn = null;
        try { vn = k.GetValueNames(); }
        catch { }

        if (vn != null)
        {
            foreach (string n in vn)
            {
                // Does the value NAME contain the keyword?
                bool hit = n.IndexOf(kw, StringComparison.OrdinalIgnoreCase) >= 0;

                if (!hit)
                {
                    // Read the value DATA. Unreadable values are skipped.
                    object d;


                    // DoNotExpandEnvironmentNames keeps the data as it is stored.
                    try { d = k.GetValue(n, null, RegistryValueOptions.DoNotExpandEnvironmentNames); }
                    catch { continue; }


                    // Does the DATA contain the keyword?
                    hit = DataToString(d).IndexOf(kw, StringComparison.OrdinalIgnoreCase) >= 0;
                }


                // Remember the match (folder path and value name).
                if (hit) valueHits.Add(new string[] { path, n });


                // Too many matches: stop the whole scan.
                if (keyHits.Count + valueHits.Count > MaxItems) { tooMany = true; return; }
            }
        }


        // Go through the sub folders. A folder whose name contains the keyword
        // is remembered, then the scan continues inside it.
        if (depth > 400) return;

        string[] names;
        try { names = k.GetSubKeyNames(); }
        catch { return; }

        foreach (string s in names)
        {
            // Stop at once if the limit was reached.
            if (tooMany) return;


            // The full path of the sub folder.
            string cp = path + "\\" + s;


            // Does the folder NAME contain the keyword? Then remember it.
            if (s.IndexOf(kw, StringComparison.OrdinalIgnoreCase) >= 0) keyHits.Add(cp);


            // Too many matches: stop the whole scan.
            if (keyHits.Count + valueHits.Count > MaxItems) { tooMany = true; return; }


            // Open the sub folder for reading. Errors are ignored here.
            RegistryKey c = null;
            try { c = k.OpenSubKey(s, false); }
            catch { }

            if (c == null)
            {
                // Could not open it: count it as done and move on.
                done++;
                Report("Scanning", done, total);
                continue;
            }


            // Scan everything inside it, and always close it afterwards.
            try { Scan(c, cp, depth + 1); }
            finally { c.Close(); }
        }
    }


    // ---------------- review before deleting ----------------

    // Throws away every key that was pressed in the meantime, so a stray
    // key press cannot answer a question before the user has read it.
    static void FlushKeys()
    {
        // Errors are ignored, for example when no console is attached.
        try { while (Console.KeyAvailable) Console.ReadKey(true); }
        catch { }
    }


    // Reads one line typed by the user. If the console was closed, stop.
    static string ReadLineOrFail()
    {
        string s = Console.ReadLine();


        // Null means the input was closed: stop with an error.
        if (s == null) throw new IOException("The console input was closed.");
        return s;
    }


    // Replaces control characters, so one item always stays on one line.
    static string Clean(string s)
    {
        StringBuilder sb = new StringBuilder(s.Length);


        // Every character below a space becomes a question mark.
        foreach (char c in s) sb.Append(c < ' ' ? '?' : c);
        return sb.ToString();
    }


    // Text that describes an item (used in the review file and in the log).
    static string DisplayOf(Item it)
    {
        // A folder: its path.
        if (it.IsKey) return it.KeyPath;


        // A value: the path of its folder, an arrow and the value name.
        return it.KeyPath + "  ->  " + ((it.Name.Length == 0) ? "(default)" : it.Name);
    }


    // Short preview of the data of a value, shown in the review file.
    static string Preview(object d)
    {
        // No data at all.
        if (d == null) return "(empty)";


        // Binary data is not shown, only its size.
        byte[] b = d as byte[];
        string s;
        if (b != null) s = "(binary data, " + b.Length + " bytes)";
        else s = DataToString(d);


        // Cut very long data first (faster), then clean it.
        // The # sign is replaced, because it is used for the item numbers.
        if (s.Length > 200) s = s.Substring(0, 200);
        s = Clean(s).Replace("#", "_");


        // Cut the text again for a short, tidy preview line.
        if (s.Length > 90) s = s.Substring(0, 90) + " ...";
        return s;
    }


    // Counts the sub folders and values below a folder, for the review file.
    // Stops counting after 100000 sub folders, the review shows 100000+ then.
    static void CountTree(RegistryKey k, ref long subs, ref long vals, int depth)
    {
        // Add the number of values of this folder.
        try { vals += k.ValueCount; }
        catch { }


        // Stop at the depth limit or when the count is already very high.
        if (depth > 400 || subs > 100000) return;

        string[] names;
        try { names = k.GetSubKeyNames(); }
        catch { return; }

        foreach (string s in names)
        {
            // Every sub folder counts as one.
            subs++;
            if (subs > 100000) return;


            // Open the sub folder for reading. Errors are ignored here.
            RegistryKey c = null;
            try { c = k.OpenSubKey(s, false); }
            catch { }
            if (c == null) continue;


            // Count what is inside it, and always close it afterwards.
            try { CountTree(c, ref subs, ref vals, depth + 1); }
            finally { c.Close(); }
        }
    }


    // Builds the second line of an item: for a folder how much is inside it,
    // for a value a preview of its data.
    string DescribeItem(Item it)
    {
        // Open the folder of the item for reading.
        string err;
        RegistryKey k = OpenPath(it.KeyPath, false, out err);
        if (k == null) return "(details could not be read)";

        try
        {
            if (it.IsKey)
            {
                // A folder: count what is inside it.
                long subs = 0;
                long vals = 0;
                CountTree(k, ref subs, ref vals, 0);
                string subText = (subs > 100000) ? "100000+" : subs.ToString();
                return "contains " + subText + " subfolders and " + vals + " values - the whole folder will be deleted";
            }


            // A value: show a preview of its data.
            object d = k.GetValue(it.Name, null, RegistryValueOptions.DoNotExpandEnvironmentNames);
            return "data: " + Preview(d);
        }
        catch { return "(details could not be read)"; }
        finally
        {
            // Hive roots must never be closed, only real sub folders.
            if (it.KeyPath.IndexOf('\\') >= 0) k.Close();
        }
    }


    // Turns the found folders and values into one numbered, sorted list.
    void BuildItems()
    {
        // One item for every found folder.
        foreach (string p in keyHits)
        {
            Item it = new Item();
            it.IsKey = true;
            it.KeyPath = p;
            it.Name = "";
            items.Add(it);
        }


        // One item for every found value.
        foreach (string[] v in valueHits)
        {
            Item it = new Item();
            it.IsKey = false;
            it.KeyPath = v[0];
            it.Name = v[1];
            items.Add(it);
        }


        // Sort by path, so a folder is followed by what is inside it.
        // The backslash is replaced so sub folders stay next to their parent.
        foreach (Item it in items) it.SortKey = it.KeyPath.Replace('\\', '\u0001');
        items.Sort(delegate(Item a, Item b)
        {
            // First by path.
            int c = string.Compare(a.SortKey, b.SortKey, StringComparison.OrdinalIgnoreCase);
            if (c != 0) return c;


            // Same path: the folder comes before its values.
            if (a.IsKey != b.IsKey) return a.IsKey ? -1 : 1;


            // Same folder: sort the values by name.
            return string.Compare(a.Name, b.Name, StringComparison.OrdinalIgnoreCase);
        });


        // Give every item its number and its description line.
        lastPct = -1;
        Report("Listing", 0, items.Count);
        for (int i = 0; i < items.Count; i++)
        {
            items[i].Id = i + 1;
            items[i].Delete = true;
            items[i].Info = DescribeItem(items[i]);
            Report("Listing", i + 1, items.Count);
        }


        // Show 100 percent at the end and move to the next line.
        lastPct = -1;
        Report("Listing", items.Count, items.Count);
        Console.WriteLine();
    }


    // Writes the review file. Every item starts with [DELETE].
    // The file is UTF-8 with a byte order mark, so Notepad keeps all
    // special characters when the user saves it.
    void WriteReview()
    {
        // Count folders and values for the "Found" line.
        int keyCount = 0;
        int valCount = 0;
        foreach (Item it in items) { if (it.IsKey) keyCount++; else valCount++; }

        StreamWriter w = new StreamWriter(reviewFile, false, new UTF8Encoding(true));
        try
        {
            string line = "==========================================================";
            string thin = "----------------------------------------------------------";


            // Top of the file: how to use it. Every number is followed by an
            // empty line, so the points are easy to read one by one.
            w.WriteLine(line);
            w.WriteLine("  SWRC - REVIEW BEFORE DELETING");
            w.WriteLine(line);
            w.WriteLine();
            w.WriteLine("  HOW TO USE THIS FILE");
            w.WriteLine();
            w.WriteLine();
            w.WriteLine("  1. Every line that starts with [DELETE] WILL BE DELETED.");
            w.WriteLine();
            w.WriteLine("  2. To KEEP an item, remove the text [DELETE] from the start of");
            w.WriteLine("     its line. Leave everything else on the line as it is.");
            w.WriteLine();
            w.WriteLine("  3. Do not change the numbers. The program uses them to find");
            w.WriteLine("     the items again.");
            w.WriteLine();
            w.WriteLine("  4. Save the file (Ctrl + S) and close it. Then go back to the");
            w.WriteLine("     SWRC window best with: Alt + Tab and press Enter.");
            w.WriteLine();
            w.WriteLine("  5. If the start of a line is damaged, for example [DELETE or");
            w.WriteLine("     [DELET], that item is NOT deleted. It is skipped, and the log");
            w.WriteLine("     file names the damaged start as the reason.");
            w.WriteLine();
            w.WriteLine("  6. A folder marked [DELETE] is deleted with EVERYTHING inside it,");
            w.WriteLine("     all its sub folders and all its values, whatever their own");
            w.WriteLine("     lines say. To keep an item, also remove [DELETE] from the");
            w.WriteLine("     line of every folder above it.");
            w.WriteLine();
            w.WriteLine("  7. If you wish to quit, nothing will be changed. Just close the");
            w.WriteLine("     SWRC window.");
            w.WriteLine();
            w.WriteLine(line);
            w.WriteLine();
            w.WriteLine("  Keyword : " + kw);
            w.WriteLine();
            w.WriteLine("  Found   : " + keyCount + " folders and " + valCount + " values");
            w.WriteLine();
            w.WriteLine(line);


            // The list of found items.
            string lastHive = "";
            foreach (Item it in items)
            {
                // A new heading for every registry branch (hive).
                int i = it.KeyPath.IndexOf('\\');
                string hive = (i < 0) ? it.KeyPath : it.KeyPath.Substring(0, i);
                if (hive != lastHive)
                {
                    w.WriteLine();
                    w.WriteLine();
                    w.WriteLine(thin);
                    w.WriteLine("  " + hive);
                    w.WriteLine(thin);
                    w.WriteLine();
                    w.WriteLine();
                    lastHive = hive;
                }


                // The item line, then its description, then two empty lines.
                string kind = it.IsKey ? "FOLDER " : "VALUE  ";
                w.WriteLine("[DELETE] #" + it.Id.ToString("D5") + " " + kind + ": " + Clean(DisplayOf(it)));
                w.WriteLine("                         " + it.Info);
                w.WriteLine();
                w.WriteLine();
            }
        }
        finally
        {
            // Always close the file, so Notepad can open it.
            w.Close();
        }
    }


    // Opens the review file in Notepad. It does NOT wait for Notepad to
    // close, the user confirms with Enter instead.
    void OpenEditor()
    {
        try
        {
            // The file path is put in quotes, because it contains spaces.
            ProcessStartInfo psi = new ProcessStartInfo("notepad.exe", "\"" + reviewFile + "\"");
            Process.Start(psi);
        }
        catch (Exception e)
        {
            // Notepad could not be started: tell the user to open the file.
            Console.WriteLine("  Could not open Notepad automatically: " + Reason(e));
            Console.WriteLine("  Please open this file yourself:");
            Console.WriteLine("  " + reviewFile);
        }
    }


    // Checks if another program still uses the review file.
    // Two checks: (1) the file cannot be opened exclusively, (2) a window
    // title contains the file name (Notepad does not lock its file, but it
    // shows the file name in its title).
    static bool IsInUse(string file)
    {
        // Check 1: try to open the file so that nobody else may use it.
        try
        {
            using (FileStream fs = new FileStream(file, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { }
        }
        catch (IOException) { return true; }


        // Check 2: look for a window whose title contains the file name.
        string name = Path.GetFileName(file);
        try
        {
            foreach (Process p in Process.GetProcesses())
            {
                try
                {
                    if (p.MainWindowTitle.IndexOf(name, StringComparison.OrdinalIgnoreCase) >= 0) return true;
                }
                catch { }
            }
        }
        catch { }


        // Nothing found: the file is free.
        return false;
    }


    // Reads the review file after the user saved it, and decides for every
    // item if it is deleted, kept by the user, or skipped (damaged line).
    void ParseReview()
    {
        // Start with "kept". Only an exact [DELETE] start changes that.
        foreach (Item it in items)
        {
            it.Delete = false;
            it.InFolder = false;
            it.Damage = null;
            it.Note = "its line was removed from the review file";
        }


        // Remembers which numbers were already found in the file.
        bool[] seen = new bool[items.Count + 1];
        unknownLines = 0;


        // Read the whole file. It is UTF-8, with or without a byte order mark.
        string[] lines = File.ReadAllLines(reviewFile, Encoding.UTF8);
        foreach (string ln in lines)
        {
            // Lines without an item number (headings, empty lines) are ignored.
            Match m = IdLine.Match(ln);
            if (!m.Success) continue;


            // The number must belong to a real item.
            int id = int.Parse(m.Groups["id"].Value, CultureInfo.InvariantCulture);
            if (id < 1 || id > items.Count) { unknownLines++; continue; }


            // The text before the number and the word FOLDER or VALUE.
            Item it = items[id - 1];
            string pre = m.Groups["pre"].Value;
            bool lineIsKey = (m.Groups["kind"].Value == "FOLDER");


            // The same number on two lines: never delete that item.
            if (seen[id])
            {
                it.Delete = false;
                it.Note = null;
                it.Damage = "its number appears on more than one line of the review file";
                continue;
            }
            seen[id] = true;
            it.Note = null;


            // Decide what the start of the line means.
            if (lineIsKey != it.IsKey)
                it.Damage = "the word FOLDER or VALUE on its line was changed";
            else if (pre == "[DELETE] ")
                it.Delete = true;                       // exact start: delete
            else if (pre.Trim().Length == 0)
                it.Delete = false;                      // start removed: keep
            else
                it.Damage = "the start of its line is not exactly [DELETE] (found: " + pre.Trim() + ")";
        }
    }


    // Finds items that are NOT marked for deletion but lie inside a folder
    // that IS marked for deletion. They are deleted together with that
    // folder. This does not stop anything, it only makes the log and the
    // counts on the screen correct.
    void MarkInsideDeleted()
    {
        // A list of all folders that are marked [DELETE].
        Dictionary<string, bool> del = new Dictionary<string, bool>(StringComparer.OrdinalIgnoreCase);
        foreach (Item it in items)
        {
            if (it.Delete && it.IsKey) del[it.KeyPath] = true;
        }

        foreach (Item it in items)
        {
            // Items that are marked themselves need no check.
            if (it.Delete) continue;

            string p = it.KeyPath;


            // A value lies inside its own folder, so that folder counts as well.
            bool hit = (!it.IsKey) && del.ContainsKey(p);


            // Walk up through all folders above the item.
            while (!hit)
            {
                int i = p.LastIndexOf('\\');
                if (i < 0) break;
                p = p.Substring(0, i);
                if (del.ContainsKey(p)) hit = true;
            }
            it.InFolder = hit;
        }
    }


    // The question and answer loop. It ends only when the user types Yes.
    void ReviewLoop()
    {
        bool first = true;
        while (true)
        {
            Console.WriteLine();


            // The first time the full instructions are shown, later only a
            // short line. Every number is followed by an empty line.
            if (first)
            {
                Console.WriteLine("  The review file is opened in Notepad:");
                Console.WriteLine("  " + reviewFile);
                Console.WriteLine();
                Console.WriteLine("  WHAT TO DO:");
                Console.WriteLine();
                Console.WriteLine("   1. Remove [DELETE] from the start of every line you want to KEEP.");
                Console.WriteLine();
                Console.WriteLine("   2. Save the file (Ctrl + S) and close it.");
                Console.WriteLine();
                Console.WriteLine("   3. Come back to this window with best: Alt + Tab.");
                Console.WriteLine();
                Console.WriteLine("   4. Press Enter here.");
                Console.WriteLine();
                Console.WriteLine("  Reminder: a folder marked [DELETE] is deleted with everything inside it.");
                Console.WriteLine("  Nothing is deleted before you confirm.");
                Console.WriteLine("  If you wish to quit, nothing will be changed. Just close this window.");
            }
            else
            {
                Console.WriteLine("  The review file is opened again:");
                Console.WriteLine("  " + reviewFile);
            }
            first = false;


            // Open the review file in Notepad.
            OpenEditor();


            // Wait until the user says the file is saved and closed.
            Console.WriteLine();
            Console.Write("  When the file is saved and closed, press Enter: ");
            FlushKeys();
            ReadLineOrFail();


            // Do not go on while another program still uses the file.
            while (IsInUse(reviewFile))
            {
                Console.WriteLine();
                Console.WriteLine("  The review file is still open in another program.");
                Console.WriteLine("  Save it, close it, then press Enter to check again.");
                Console.Write("  Press Enter: ");
                FlushKeys();
                ReadLineOrFail();
            }


            // Read the file, then find items that lie inside a deleted folder.
            ParseReview();
            MarkInsideDeleted();


            // Count the choices for the summary on the screen.
            int delKeys = 0;
            int delVals = 0;
            int kept = 0;
            int damaged = 0;
            foreach (Item it in items)
            {
                if (it.Delete) { if (it.IsKey) delKeys++; else delVals++; }
                else if (it.InFolder) { }
                else if (it.Damage != null) damaged++;
                else kept++;
            }


            // Show what will happen and ask for the final answer.
            Console.WriteLine();
            Console.WriteLine("  YOUR CHOICES:");
            Console.WriteLine("    Will be deleted : " + (delKeys + delVals) + " items (" + delKeys + " folders, " + delVals + " values)");
            Console.WriteLine("                      and everything inside the folders");
            Console.WriteLine("    Kept by you     : " + kept + " items");
            Console.WriteLine("    Skipped         : " + damaged + " items (damaged start of the line, see the log)");
            if (unknownLines > 0)
                Console.WriteLine("    Ignored lines   : " + unknownLines + " (unknown numbers)");
            Console.WriteLine();
            Console.WriteLine("  Yes = delete the marked items now.");
            Console.WriteLine("  No  = open the review file again.");
            Console.WriteLine("  If you wish to quit, nothing will be changed. Just close this window.");
            Console.WriteLine();
            Console.Write("  Do you want to delete now? Type Yes or No: ");
            FlushKeys();
            string answer = ReadLineOrFail();


            // Only Yes (in any letter case) ends the loop.
            if (answer.Trim().Equals("Yes", StringComparison.OrdinalIgnoreCase)) return;


            // Anything else: the loop starts again and opens the file again.
        }
    }


    // Writes the choices of the user to the log: kept and skipped items.
    // Deleted items are written later, at the moment they are deleted.
    void SaveChoicesToLog()
    {
        // Heading for this part of the log.
        log.WriteLine("----------------------------------------------------------");
        log.WriteLine("  YOUR CHOICES IN THE REVIEW FILE");
        log.WriteLine("----------------------------------------------------------");
        log.WriteLine();

        int marked = 0;
        foreach (Item it in items)
        {
            // The text of the entry: the number and the path.
            string text = "#" + it.Id.ToString("D5") + "  " + Clean(DisplayOf(it));


            // Marked items are counted here and logged when they are deleted.
            if (it.Delete) { marked++; continue; }

            if (it.InFolder)
            {
                // Not marked, but inside a folder that is marked: it goes with the folder.
                Log("WITH FOLDER", text + "  (the folder above it is marked [DELETE], so it is deleted together with that folder)");
                continue;
            }

            if (it.Damage != null)
            {
                // Damaged line start: skipped, with the reason in the log.
                Skip(it.IsKey ? "SKIPPED FOLDER" : "SKIPPED VALUE", text, "NOT deleted, because " + it.Damage);
            }
            else
            {
                // The user removed [DELETE] on purpose: kept.
                KeptByUser++;
                Log("KEPT BY USER", text + ((it.Note != null) ? "  (" + it.Note + ")" : ""));
            }
        }


        // Totals of this part of the log.
        if (unknownLines > 0)
        {
            log.WriteLine("  " + unknownLines + " lines with unknown numbers were ignored.");
            log.WriteLine();
        }
        log.WriteLine("  Items marked [DELETE] : " + marked);
        log.WriteLine();
        log.WriteLine("  Items kept by the user: " + KeptByUser);
        log.WriteLine();
    }


    // ---------------- deleting ----------------

    // Opens a folder from its full path text. Returns null if it does not
    // exist (err stays empty) or if it cannot be opened (err has the cause).
    static RegistryKey OpenPath(string path, bool write, out string err)
    {
        err = null;


        // Split the path into the hive name and the rest.
        int i = path.IndexOf('\\');
        string hive = (i < 0) ? path : path.Substring(0, i);
        RegistryKey b = Base(hive);
        if (b == null) { err = "Unknown registry hive"; return null; }


        // A path without a backslash is the hive root itself.
        if (i < 0) return b;


        // Open the folder below the hive, for reading or for writing.
        try { return b.OpenSubKey(path.Substring(i + 1), write); }
        catch (Exception e) { err = Reason(e); return null; }
    }


    // Deletes everything that was chosen, folders first, then values.
    void DeleteAll()
    {
        // Shortest path first, so a parent folder is deleted before its children.
        keyHits.Sort(delegate(string a, string b) { return a.Length.CompareTo(b.Length); });


        // The total number of items is used for the percentage.
        long t = keyHits.Count + valueHits.Count;
        long d = 0;
        lastPct = -1;
        Report("Deleting", 0, t);


        // First all folders.
        foreach (string path in keyHits)
        {
            DeleteKey(path);
            d++;
            Report("Deleting", d, t);
        }


        // Then all values.
        foreach (string[] v in valueHits)
        {
            DeleteValue(v[0], v[1]);
            d++;
            Report("Deleting", d, t);
        }


        // Show 100 percent at the end and move to the next line.
        lastPct = -1;
        Report("Deleting", t, t);
        Console.WriteLine();
    }


    // Backs up and then deletes one folder with everything inside it.
    void DeleteKey(string path)
    {
        // Open the folder for reading, to be able to back it up.
        string err;
        RegistryKey r = OpenPath(path, false, out err);
        if (r == null)
        {
            // No error text means the folder is already gone (deleted together
            // with its parent), so it is silently ignored.
            if (err != null) Skip("SKIPPED FOLDER", path, err);
            return;
        }


        // Save the whole folder to the backup file BEFORE deleting anything.
        bool backedUp = false;
        try
        {
            WriteKey(r, path, 0);
            bak.Flush();
            backedUp = true;
        }
        catch (Exception e1)
        {
            // If the backup is not complete the folder is NOT deleted.
            bak.Write("; The backup of the folder above is incomplete, the folder was NOT deleted.\r\n\r\n");
            bak.Flush();
            Skip("SKIPPED FOLDER", path, "Backup failed, folder not deleted: " + Reason(e1));
        }
        finally
        {
            r.Close();
        }
        if (!backedUp) return;


        // A folder is deleted through its parent folder.
        int i = path.LastIndexOf('\\');
        string parentPath = path.Substring(0, i);
        string name = path.Substring(i + 1);


        // Open the parent folder for writing.
        RegistryKey p = OpenPath(parentPath, true, out err);
        if (p == null)
        {
            Skip("SKIPPED FOLDER", path, (err == null) ? "Parent folder not found" : err);
            return;
        }

        try
        {
            // Delete the folder and everything inside it.
            p.DeleteSubKeyTree(name);
            KeysDeleted++;
            Log("DELETED FOLDER", path);
        }
        catch (Exception e2)
        {
            Skip("SKIPPED FOLDER", path, Reason(e2));
        }
        finally
        {
            // Hive roots must never be closed, only real sub folders.
            if (parentPath.IndexOf('\\') >= 0) p.Close();
        }
    }


    // Backs up and then deletes one whole value.
    void DeleteValue(string path, string name)
    {
        // The text used in the log for this value.
        string shown = path + "  ->  " + ((name.Length == 0) ? "(default)" : name);


        // Open the folder of the value for writing.
        string err;
        RegistryKey k = OpenPath(path, true, out err);
        if (k == null)
        {
            if (err != null) Skip("SKIPPED VALUE", shown, err);
            return;
        }

        try
        {
            // The value may already be gone, for example with its folder.
            if (Array.IndexOf(k.GetValueNames(), name) < 0) return;


            // Save the value to the backup file BEFORE deleting it.
            try
            {
                bak.Write("[" + path + "]\r\n");
                WriteValue(k, name);
                bak.Write("\r\n");
                bak.Flush();
            }
            catch (Exception e1)
            {
                // No complete backup: the value is NOT deleted.
                Skip("SKIPPED VALUE", shown, "Backup failed, value not deleted: " + Reason(e1));
                return;
            }


            // Now delete the value.
            try
            {
                k.DeleteValue(name, false);
                ValuesDeleted++;
                Log("DELETED VALUE", shown);
            }
            catch (Exception e2)
            {
                Skip("SKIPPED VALUE", shown, Reason(e2));
            }
        }
        catch (Exception e3)
        {
            Skip("SKIPPED VALUE", shown, Reason(e3));
        }
        finally
        {
            // Hive roots must never be closed, only real sub folders.
            if (path.IndexOf('\\') >= 0) k.Close();
        }
    }


    // ---------------- backup writer (.reg format) ----------------

    // Writes a folder, all its values and all its sub folders to the backup file.
    // Any read error stops the backup, so the folder is then not deleted.
    void WriteKey(RegistryKey k, string path, int depth)
    {
        // Protects from endless loops.
        if (depth > 400) throw new IOException("Folder tree is too deep");


        // The folder name in square brackets, as the .reg format requires.
        bak.Write("[" + path + "]\r\n");


        // All values of this folder.
        foreach (string n in k.GetValueNames()) WriteValue(k, n);
        bak.Write("\r\n");


        // All sub folders, one after the other.
        foreach (string s in k.GetSubKeyNames())
        {
            RegistryKey c = k.OpenSubKey(s, false);
            if (c == null) continue;
            try { WriteKey(c, path + "\\" + s, depth + 1); }
            finally { c.Close(); }
        }
    }


    // Writes one value as a line of the .reg file.
    // The name @ means the default value of the folder.
    void WriteValue(RegistryKey k, string name)
    {
        // Read the exact type and the raw bytes of the value.
        int type;
        byte[] data = Query(k, name, out type);


        // The name in quotes, or @ for the default value.
        string nm = (name.Length == 0) ? "@" : "\"" + Esc(name) + "\"";
        bak.Write(nm + "=" + FormatValue(type, data) + "\r\n");
    }


    // Reads the exact type and raw bytes of a value. If the value is
    // bigger than expected, the read is repeated with a bigger buffer.
    static byte[] Query(RegistryKey k, string name, out int type)
    {
        SafeRegistryHandle h = k.Handle;
        int len = 0;
        type = 0;


        // First call only asks how many bytes are needed.
        int rc = RegQueryValueEx(h, name, IntPtr.Zero, out type, null, ref len);
        if (rc != 0 && rc != 234) throw new IOException("Could not read value, error " + rc);


        // Second call reads the bytes. It is repeated if the value changed.
        for (int t = 0; t < 8; t++)
        {
            byte[] buf = new byte[len];
            int got = len;
            rc = RegQueryValueEx(h, name, IntPtr.Zero, out type, buf, ref got);
            if (rc == 0)
            {
                // Cut the buffer to the number of bytes that were really read.
                if (got != buf.Length) Array.Resize(ref buf, got);
                return buf;
            }


            // Error 234 means the buffer was too small, try again.
            if (rc != 234) throw new IOException("Could not read value, error " + rc);
            len = got;
        }
        throw new IOException("Value kept changing while it was read");
    }


    // Adds the escape characters that the .reg format needs for text.
    static string Esc(string s)
    {
        return s.Replace("\\", "\\\\").Replace("\"", "\\\"");
    }


    // Tries to turn the bytes of a text value into normal readable text.
    // Returns null if that is not safe, then the hex form is used instead.
    static string TextOf(byte[] d)
    {
        // The data must have an even length and end with a zero character.
        if (d.Length < 2 || d.Length % 2 != 0) return null;
        if (d[d.Length - 1] != 0 || d[d.Length - 2] != 0) return null;


        // Convert without the final zero character.
        string s = Encoding.Unicode.GetString(d, 0, d.Length - 2);


        // Broken characters or control characters: use the hex form instead.
        if (s.IndexOf('\uFFFD') >= 0) return null;
        foreach (char c in s) { if (c < ' ') return null; }
        return s;
    }


    // Writes bytes as hex numbers separated by commas, with a line break
    // after every 25 bytes, the same way regedit does it.
    static string Hex(byte[] d)
    {
        StringBuilder sb = new StringBuilder(d.Length * 3 + 16);
        for (int i = 0; i < d.Length; i++)
        {
            // Every byte as two hex digits.
            sb.Append(d[i].ToString("x2"));

            if (i < d.Length - 1)
            {
                // A comma after every byte except the last one.
                sb.Append(',');


                // A backslash and a new line after every 25 bytes.
                if ((i + 1) % 25 == 0) sb.Append("\\\r\n  ");
            }
        }
        return sb.ToString();
    }


    // Builds the right side of a value line for the .reg file,
    // depending on the value type (1 text, 3 binary, 4 number, others hex).
    static string FormatValue(int type, byte[] d)
    {
        // A normal number (DWORD): eight hex digits.
        if (type == 4 && d.Length == 4) return "dword:" + BitConverter.ToUInt32(d, 0).ToString("x8");


        // A text: readable text if it is safe, otherwise the hex form.
        if (type == 1)
        {
            string s = TextOf(d);
            if (s != null) return "\"" + Esc(s) + "\"";
        }


        // Binary data and all other types: hex numbers.
        string prefix = (type == 3) ? "hex:" : "hex(" + type.ToString("x") + "):";
        return prefix + Hex(d);
    }
}
'@


# Compile the C# engine, create it with the keyword, backup folder and
# time stamp, and run it. Any error is shown and reported to the batch
# part with exit code 1.
try {
    # The compile takes a few seconds, this line shows that the program
    # is working and not frozen.
    Write-Host -NoNewline '  Loading the engine . . . '

    Add-Type -TypeDefinition $src -Language CSharp

    Write-Host 'done'
    Write-Host ''


    # Time stamp with seconds, so file names are never reused.
    $stamp = Get-Date -Format 'dd-MM-yyyy_HH-mm-ss'


    # Create the engine with the keyword, the folder and the time stamp.
    $eng = New-Object SwrcEngine -ArgumentList $env:SWRC_KW, $env:SWRC_BKDIR, $stamp


    # Run the engine. It does the search, the review and the deleting.
    $eng.Run()
} catch {
    # Show the error and tell the batch part with exit code 1.
    Write-Host ''
    Write-Host ('  Error: ' + $_.Exception.Message)
    exit 1
}


# Too many matches were found: report this to the batch part with
# exit code 3, so it can ask for a new keyword.
if ($eng.TooMany) { exit 3 }


# Totals shown on the screen after a successful run, then exit code 0.
Write-Host ''
Write-Host ('  Folders deleted: ' + $eng.KeysDeleted)
Write-Host ('  Values deleted : ' + $eng.ValuesDeleted)
Write-Host ('  Skipped        : ' + $eng.Skipped + '  (see the log file)')
exit 0