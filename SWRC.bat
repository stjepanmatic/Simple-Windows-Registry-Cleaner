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


REM  The backup and the log file are saved in a folder called
REM  Registry backup on the Desktop.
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
echo   that mentions this keyword. This can cause:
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
REM  Only static text is shown here. The percentage counters are printed
REM  by the PowerShell part below.
REM ---------------------------------------------------------------------


REM  Clear the screen and print the title banner.
call :header


REM  The information shown while the engine works.
echo   Cleaning in progress - keyword: [!KW!]
echo.
echo   This may take a long time. Please do not close this window.
echo   Protected items (for example BAM entries) are skipped automatically.
echo   Skipped items are listed with their reason in the log file.
echo.
echo   REMINDER: while it is scanning or deleting, do not click inside
echo   this window.
echo   A click FREEZES the process until you press best: "Esc" to continue.
echo.
echo   Starting, please wait . . .
echo.


REM  Hand the keyword and the backup folder to PowerShell through
REM  environment variables. This is safe against code injection.
set "SWRC_KW=!KW!"
set "SWRC_BKDIR=!BKDIR!"


REM  Run the "search-and-delete" engine. If it reports an error,
REM  jump to the error screen.
call :clean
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

// Basic types: string, Console, Exception, DateTime, Array and others.
using System;


// Lists (the List type).
using System.Collections.Generic;


// Culture independent number and date formatting.
using System.Globalization;


// Reading and writing files (StreamWriter, Path).
using System.IO;


// Calling Windows functions (DllImport).
using System.Runtime.InteropServices;


// Text encodings (UTF8, Unicode) and StringBuilder.
using System.Text;


// Registry access (Registry, RegistryKey).
using Microsoft.Win32;


// Safe handle type that the Windows registry function needs.
using Microsoft.Win32.SafeHandles;


public class SwrcEngine
{
    // Windows function that reads a value together with its exact type
    // and raw bytes. Needed so the backup is a perfect copy of every value.
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, EntryPoint = "RegQueryValueExW")]
    static extern int RegQueryValueEx(SafeRegistryHandle hKey, string lpValueName, IntPtr lpReserved, out int lpType, byte[] lpData, ref int lpcbData);


    // The five main registry branches (hives) that are searched.
    static readonly string[] Hives = new string[] { "HKEY_LOCAL_MACHINE", "HKEY_CURRENT_USER", "HKEY_CLASSES_ROOT", "HKEY_USERS", "HKEY_CURRENT_CONFIG" };


    // The variables of the engine.
    string kw;      // the keyword typed by the user
    string dir;     // folder where backup and log are saved
    string stamp;   // date and time used in the file names
    List<string> keyHits = new List<string>();        // folders whose name contains the keyword
    List<string[]> valueHits = new List<string[]>();  // values (folder path, value name) that match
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
    // movement from the first second. It shows how many files were counted.
    void PrintCount()
    {
        Console.Write("\r  Preparing : " + counted.ToString("N0", CultureInfo.InvariantCulture) + " files counted");
    }


    // Main procedure: opens the files, counts, scans, deletes, writes the summary.
    public void Run()
    {
        // The full paths of the two files that belong to this run.
        string backupFile = Path.Combine(dir, "Deleted_registry_backup_" + stamp + ".reg");
        string logFile = Path.Combine(dir, "Log_" + stamp + ".txt");


        // The backup is Unicode because the .reg format requires it.
        bak = new StreamWriter(backupFile, false, Encoding.Unicode);
        log = new StreamWriter(logFile, false, Encoding.UTF8);

        try
        {
            // Every log line is saved at once, so the log survives a crash.
            log.AutoFlush = true;


            // Required first line of every .reg file.
            bak.Write("Windows Registry Editor Version 5.00\r\n\r\n");
            bak.Flush();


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


            // Show the final number and move to the next line.
            PrintCount();
            Console.WriteLine();


            // Phase 2: scan every folder and remember what matches.
            done = 0;
            lastPct = -1;
            Report("Scanning", 0, total);
            foreach (string h in Hives) Scan(Base(h), h, 0);


            // Show 100 percent at the end of the scan.
            lastPct = -1;
            Report("Scanning", total, total);
            Console.WriteLine();


            // The scan result is written to the log BEFORE anything is deleted.
            log.WriteLine("  SCAN RESULT: " + keyHits.Count + " folders and " + valueHits.Count + " values were found.");
            log.WriteLine();
            log.WriteLine();
            Console.WriteLine("  Found " + keyHits.Count + " folders and " + valueHits.Count + " values.");


            // Nothing found: nothing to delete.
            if (keyHits.Count + valueHits.Count == 0)
            {
                Console.WriteLine("  Nothing was found. Nothing was deleted.");
                WriteFooter();
                return;
            }


            // Heading for the deleting part of the log.
            log.WriteLine("----------------------------------------------------------");
            log.WriteLine("  DELETING");
            log.WriteLine("----------------------------------------------------------");
            log.WriteLine();


            // Phase 3: back up and delete everything that was found.
            Console.WriteLine();
            DeleteAll();


            // Footer of the log file with the totals.
            WriteFooter();
        }
        finally
        {
            // Always close both files, even after an error.
            bak.Close();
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
        log.WriteLine("  Skipped        : " + Skipped);
        log.WriteLine();
        log.WriteLine(line);
    }


    // ---------------- counting and scanning ----------------

    // Counts a folder and everything below it. Unreadable folders are counted
    // as one so the total stays correct. Depth limit stops endless loops.
    // The live counter on the screen is updated every 2000 files.
    long CountKeys(RegistryKey k, int depth)
    {
        // This folder itself counts as one.
        long n = 1;
        counted++;


        // Update the live counter on the screen every 2000 files.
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
    void Scan(RegistryKey k, string path, int depth)
    {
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
            // The full path of the sub folder.
            string cp = path + "\\" + s;


            // Does the folder NAME contain the keyword? Then remember it.
            if (s.IndexOf(kw, StringComparison.OrdinalIgnoreCase) >= 0) keyHits.Add(cp);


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


    // Deletes everything that was found, folders first, then values.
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


    # Run the engine. It does the search and the deleting.
    $eng.Run()
} catch {
    # Show the error and tell the batch part with exit code 1.
    Write-Host ''
    Write-Host ('  Error: ' + $_.Exception.Message)
    exit 1
}


# Totals shown on the screen after a successful run, then exit code 0.
Write-Host ''
Write-Host ('  Folders deleted: ' + $eng.KeysDeleted)
Write-Host ('  Values deleted : ' + $eng.ValuesDeleted)
Write-Host ('  Skipped        : ' + $eng.Skipped + '  (see the log file)')
exit 0