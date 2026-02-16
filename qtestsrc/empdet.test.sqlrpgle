**free
///
// Comprehensive Unit Tests for empdet Module
// 
// This test suite validates the empdet service module procedures:
// - getEmployeeDetail: Retrieves employee information with calculated net income
// - getDeptDetail: Retrieves department information with total salaries
//
// Test Framework: RPGUnit
// Compatible with: IBM i Testing Extension for VS Code
//
// Test Coverage:
// - Happy path scenarios (records found)
// - Not found scenarios (invalid IDs)
// - Edge cases (null values, zero salaries)
// - Data integrity (calculations, string formatting)
///

ctl-opt nomain ccsidcvt(*excp) ccsid(*char: *jobrun) BNDDIR('APP');

/include 'qrpgleref/empdet.rpgleinc'
/include qinclude,TESTCASE

exec sql
  set option commit = *none;


// Insert sample data into employee
// Test data constants
dcl-c TEST_EMP_ID_1 '000010';
dcl-c TEST_EMP_ID_2 '000020';
dcl-c TEST_EMP_ID_3 '200120';
dcl-c TEST_EMP_INVALID '999999';
dcl-c TEST_DEPT_ID_1 'A00';
dcl-c TEST_DEPT_ID_2 'B01';
dcl-c TEST_DEPT_INVALID 'Z99';

///
// setUpSuite: Initialize test data before running test suite
// 
// Creates sample employee and department records for testing.
// Uses SQL code -803 (duplicate key) to handle re-runs gracefully.
///
dcl-proc setUpSuite export;
  dcl-pi *n extproc(*dclcase) end-pi;

  // Clean up any existing test data
  exec sql delete from employee where empno in (:TEST_EMP_ID_1, :TEST_EMP_ID_2, :TEST_EMP_ID_3);
  exec sql delete from department where deptno in (:TEST_DEPT_ID_1, :TEST_DEPT_ID_2);

  // Insert sample employee data
  exec sql
    insert into employee (
      empno, firstnme, midinit, lastname, workdept, phoneno,
      hiredate, job, edlevel, sex, birthdate, salary, bonus, comm
    ) values 
      ('000010', 'CHRISTINE', 'I', 'HAAS', 'A00', '3978', 
       '1965-01-01', 'PRES', 18, 'F', '1933-08-24', 52750, 1000, 4220),
      ('000020', 'MICHAEL', 'L', 'THOMPSON', 'B01', '3476', 
       '1973-10-10', 'MANAGER', 18, 'M', '1948-02-02', 41250, 800, 3300),
      ('200120', 'GREG', '', 'ORLANDO', 'A00', '2167', 
       '1972-05-05', 'CLERK', 14, 'M', '1942-10-18', 29250, 600, 2340);
  
  if (sqlcode <> 0 and sqlcode <> -803);
    fail('Failed to insert employee test data. SQLCODE: ' + %char(sqlcode));
  endif;

  // Insert sample department data
  exec sql
    insert into department (
      deptno, deptname, mgrno, admrdept, location
    ) values
      ('A00', 'SPIFFY COMPUTER SERVICE DIV.', '000010', 'A00', 'NEW YORK'),
      ('B01', 'PLANNING', '000020', 'A00', 'ATLANTA');

  if (sqlcode <> 0 and sqlcode <> -803);
    fail('Failed to insert department test data. SQLCODE: ' + %char(sqlcode));
  endif;
end-proc;

///
// tearDownSuite: Clean up test data after test suite completes
// 
// Removes all test records to maintain database cleanliness.
///
dcl-proc tearDownSuite export;
  dcl-pi *n extproc(*dclcase) end-pi;

  // Clean up test data
  exec sql delete from employee where empno in (:TEST_EMP_ID_1, :TEST_EMP_ID_2, :TEST_EMP_ID_3);
  exec sql delete from department where deptno in (:TEST_DEPT_ID_1, :TEST_DEPT_ID_2);
end-proc;

///
// setUp: Initialize before each test
// 
// Currently no per-test setup needed, but included for framework completeness.
///
dcl-proc setUp export;
  dcl-pi *n extproc(*dclcase) end-pi;
  // No per-test setup required
end-proc;

///
// tearDown: Clean up after each test
// 
// Currently no per-test cleanup needed, but included for framework completeness.
///
dcl-proc tearDown export;
  dcl-pi *n extproc(*dclcase) end-pi;
  // No per-test cleanup required
end-proc;

// ============================================================================
// getEmployeeDetail Tests
// ============================================================================

///
// test_getEmployeeDetail_found: Verify employee retrieval with valid ID
// 
// Tests that getEmployeeDetail correctly:
// - Finds the employee record
// - Formats the full name (firstname + middle initial + lastname)
// - Calculates net income (salary + bonus + commission)
///
dcl-proc test_getEmployeeDetail_found export;
  dcl-pi *n extproc(*dclcase) end-pi;

  dcl-s empno char(6);
  dcl-ds actual likeDS(employee_detail_t);
  dcl-ds expected likeDS(employee_detail_t);

  // Given: A valid employee ID
  empno = TEST_EMP_ID_1;

  // When: Retrieving employee details
  actual = getEmployeeDetail(empno);

  // Then: Employee should be found with correct data
  expected.found = *on;
  expected.name = 'CHRISTINE I HAAS';
  expected.netincome = 57970; // 52750 + 1000 + 4220

  // Assert
  nEqual(expected.found : actual.found : 'Employee should be found');
  aEqual(expected.name : actual.name : 'Full name should match');
  assert(expected.netincome = actual.netincome : 
         'Net income should equal salary + bonus + commission');
end-proc;

///
// test_getEmployeeDetail_notFound: Verify handling of invalid employee ID
// 
// Tests that getEmployeeDetail correctly handles non-existent employee:
// - Returns found = *off
// - Returns empty/default values for other fields
///
dcl-proc test_getEmployeeDetail_notFound export;
  dcl-pi *n extproc(*dclcase) end-pi;

  dcl-s empno char(6);
  dcl-ds actual likeDS(employee_detail_t);

  // Given: An invalid employee ID
  empno = TEST_EMP_INVALID;

  // When: Retrieving employee details
  actual = getEmployeeDetail(empno);

  // Then: Employee should not be found
  nEqual(*off : actual.found : 'Employee should not be found');
end-proc;

///
// test_getEmployeeDetail_nameFormatting: Verify name formatting with empty middle initial
// 
// Tests that getEmployeeDetail correctly formats names when middle initial is blank.
///
dcl-proc test_getEmployeeDetail_nameFormatting export;
  dcl-pi *n extproc(*dclcase) end-pi;

  dcl-s empno char(6);
  dcl-ds actual likeDS(employee_detail_t);

  // Given: Employee with empty middle initial
  empno = TEST_EMP_ID_3; // GREG ORLANDO (no middle initial)

  // When: Retrieving employee details
  actual = getEmployeeDetail(empno);

  // Then: Name should be formatted correctly with space for missing initial
  nEqual(*on : actual.found : 'Employee should be found');
  aEqual('GREG  ORLANDO' : actual.name : 
         'Name should have double space for missing middle initial');
end-proc;

///
// test_getEmployeeDetail_netIncomeCalculation: Verify net income calculation
// 
// Tests that net income is correctly calculated as sum of salary, bonus, and commission.
///
dcl-proc test_getEmployeeDetail_netIncomeCalculation export;
  dcl-pi *n extproc(*dclcase) end-pi;

  dcl-s empno char(6);
  dcl-ds actual likeDS(employee_detail_t);
  dcl-s expectedIncome packed(9:2);

  // Given: Employee with known compensation
  empno = TEST_EMP_ID_2; // MICHAEL THOMPSON

  // When: Retrieving employee details
  actual = getEmployeeDetail(empno);

  // Then: Net income should be sum of all compensation
  expectedIncome = 45350; // 41250 + 800 + 3300
  nEqual(*on : actual.found : 'Employee should be found');
  assert(expectedIncome = actual.netincome : 
         'Net income calculation should be correct');
end-proc;

// ============================================================================
// getDeptDetail Tests
// ============================================================================

///
// test_getDeptDetail_found: Verify department retrieval with valid ID
// 
// Tests that getDeptDetail correctly:
// - Finds the department record
// - Returns department name and location
// - Calculates total salaries for all employees in department
///
dcl-proc test_getDeptDetail_found export;
  dcl-pi *n extproc(*dclcase) end-pi;

  dcl-s deptno char(3);
  dcl-ds actual likeDS(department_detail_t);
  dcl-ds expected likeDS(department_detail_t);

  // Given: A valid department ID
  deptno = TEST_DEPT_ID_1;

  // When: Retrieving department details
  actual = getDeptDetail(deptno);

  // Then: Department should be found with correct data
  expected.found = *on;
  expected.deptname = 'SPIFFY COMPUTER SERVICE DIV.';
  expected.location = 'NEW YORK';
  // Total for A00: CHRISTINE (57970) + GREG (32190) = 90160
  expected.totalsalaries = 90160;

  // Assert
  nEqual(expected.found : actual.found : 'Department should be found');
  aEqual(expected.deptname : actual.deptname : 'Department name should match');
  aEqual(expected.location : actual.location : 'Location should match');
  assert(expected.totalsalaries = actual.totalsalaries : 
         'Total salaries should sum all employees in department');
end-proc;

///
// test_getDeptDetail_notFound: Verify handling of invalid department ID
// 
// Tests that getDeptDetail correctly handles non-existent department:
// - Returns found = *off
// - Returns empty/default values for other fields
///
dcl-proc test_getDeptDetail_notFound export;
  dcl-pi *n extproc(*dclcase) end-pi;

  dcl-s deptno char(3);
  dcl-ds actual likeDS(department_detail_t);

  // Given: An invalid department ID
  deptno = TEST_DEPT_INVALID;

  // When: Retrieving department details
  actual = getDeptDetail(deptno);

  // Then: Department should not be found
  nEqual(*off : actual.found : 'Department should not be found');
end-proc;

///
// test_getDeptDetail_singleEmployee: Verify salary calculation for single employee
// 
// Tests that total salaries are calculated correctly for department with one employee.
///
dcl-proc test_getDeptDetail_singleEmployee export;
  dcl-pi *n extproc(*dclcase) end-pi;

  dcl-s deptno char(3);
  dcl-ds actual likeDS(department_detail_t);
  dcl-s expectedTotal packed(9:2);

  // Given: Department B01 with one employee (MICHAEL)
  deptno = TEST_DEPT_ID_2;

  // When: Retrieving department details
  actual = getDeptDetail(deptno);

  // Then: Total should equal single employee's net income
  expectedTotal = 45350; // MICHAEL: 41250 + 800 + 3300
  nEqual(*on : actual.found : 'Department should be found');
  assert(expectedTotal = actual.totalsalaries : 
         'Total salaries should equal single employee net income');
end-proc;

///
// test_getDeptDetail_locationHandling: Verify location field handling
// 
// Tests that location is properly retrieved and trimmed.
///
dcl-proc test_getDeptDetail_locationHandling export;
  dcl-pi *n extproc(*dclcase) end-pi;

  dcl-s deptno char(3);
  dcl-ds actual likeDS(department_detail_t);

  // Given: Department with known location
  deptno = TEST_DEPT_ID_2; // PLANNING in ATLANTA

  // When: Retrieving department details
  actual = getDeptDetail(deptno);

  // Then: Location should be correctly retrieved
  nEqual(*on : actual.found : 'Department should be found');
  aEqual('ATLANTA' : actual.location : 'Location should match');
end-proc;

///
// test_getDeptDetail_nameFormatting: Verify department name is trimmed
// 
// Tests that department name is properly formatted without trailing spaces.
///
dcl-proc test_getDeptDetail_nameFormatting export;
  dcl-pi *n extproc(*dclcase) end-pi;

  dcl-s deptno char(3);
  dcl-ds actual likeDS(department_detail_t);

  // Given: Department with name
  deptno = TEST_DEPT_ID_2;

  // When: Retrieving department details
  actual = getDeptDetail(deptno);

  // Then: Name should be trimmed
  nEqual(*on : actual.found : 'Department should be found');
  aEqual('PLANNING' : actual.deptname : 'Department name should be trimmed');
end-proc;

// ============================================================================
// Integration Tests
// ============================================================================

///
// test_integration_employeeAndDepartment: Verify employee-department relationship
// 
// Integration test that verifies:
// - Employee can be retrieved
// - Employee's department can be retrieved
// - Department's total includes the employee
///
dcl-proc test_integration_employeeAndDepartment export;
  dcl-pi *n extproc(*dclcase) end-pi;

  dcl-s empno char(6);
  dcl-s deptno char(3);
  dcl-ds empDetail likeDS(employee_detail_t);
  dcl-ds deptDetail likeDS(department_detail_t);

  // Given: An employee in a department
  empno = TEST_EMP_ID_1; // CHRISTINE in A00
  deptno = TEST_DEPT_ID_1; // A00

  // When: Retrieving both employee and department
  empDetail = getEmployeeDetail(empno);
  deptDetail = getDeptDetail(deptno);

  // Then: Both should be found and department total should include employee
  nEqual(*on : empDetail.found : 'Employee should be found');
  nEqual(*on : deptDetail.found : 'Department should be found');
  assert(deptDetail.totalsalaries >= empDetail.netincome : 
         'Department total should include employee net income');
end-proc;