# Unit Tests for Company System

## Overview

This directory contains comprehensive unit tests for the Company System application using the RPGUnit testing framework. The tests are designed to work with the IBM i Testing extension for VS Code.

## Test Files

### empdett.test.sqlrpgle

Comprehensive unit tests for the `empdet` service module, which provides business logic for employee and department detail retrieval.

**Module Under Test**: `qrpglesrc/empdet.sqlrpgle`

**Test Coverage**:
- ✅ Employee detail retrieval (found/not found scenarios)
- ✅ Department detail retrieval (found/not found scenarios)
- ✅ Name formatting and string handling
- ✅ Net income calculations (salary + bonus + commission)
- ✅ Total salary aggregation for departments
- ✅ Integration tests (employee-department relationships)

## Test Structure

### Test Lifecycle Procedures

| Procedure | Scope | Purpose |
|-----------|-------|---------|
| `setUpSuite` | Suite | Runs once before all tests - creates test data |
| `tearDownSuite` | Suite | Runs once after all tests - cleans up test data |
| `setUp` | Test | Runs before each test (currently no-op) |
| `tearDown` | Test | Runs after each test (currently no-op) |

### Test Data

The test suite uses the following test data:

**Employees**:
- `000010` - CHRISTINE I HAAS (PRES, Dept A00, Net: $57,970)
- `000020` - MICHAEL L THOMPSON (MANAGER, Dept B01, Net: $45,350)
- `200120` - GREG ORLANDO (CLERK, Dept A00, Net: $32,190)

**Departments**:
- `A00` - SPIFFY COMPUTER SERVICE DIV. (NEW YORK, Total: $90,160)
- `B01` - PLANNING (ATLANTA, Total: $45,350)

## Running Tests

### Using IBM i Testing Extension

1. **Open Test Explorer**: View → Testing
2. **Discover Tests**: The extension will automatically discover tests in `qtestsrc/`
3. **Run All Tests**: Click the play button at the top of Test Explorer
4. **Run Individual Test**: Click the play button next to a specific test
5. **Debug Test**: Right-click test → Debug Test

### Using Command Line (SSH/PASE)

```bash
# Navigate to project directory
cd /path/to/ibmi-company_system

# Build the test program
makei compile -f qtestsrc/empdett.test.sqlrpgle

# Run tests using RPGUnit
system "RUCRTRPG TSTPGM(CMPSYS/EMPDETT) SRCFILE(CMPSYS/QTESTSRC) SRCMBR(EMPDETT)"
system "RUCALLTST CMPSYS/EMPDETT"
```

### Using IBM i Commands

```
RUCRTRPG TSTPGM(CMPSYS/EMPDETT) SRCFILE(CMPSYS/QTESTSRC) SRCMBR(EMPDETT)
RUCALLTST CMPSYS/EMPDETT
```

## Test Cases

### getEmployeeDetail Tests

#### test_getEmployeeDetail_found
**Purpose**: Verify successful employee retrieval with valid ID  
**Given**: Valid employee ID (000010)  
**When**: Calling getEmployeeDetail()  
**Then**: Returns found=true, correct name, correct net income  

#### test_getEmployeeDetail_notFound
**Purpose**: Verify handling of non-existent employee  
**Given**: Invalid employee ID (999999)  
**When**: Calling getEmployeeDetail()  
**Then**: Returns found=false  

#### test_getEmployeeDetail_nameFormatting
**Purpose**: Verify name formatting with empty middle initial  
**Given**: Employee with blank middle initial (200120)  
**When**: Calling getEmployeeDetail()  
**Then**: Name formatted with double space for missing initial  

#### test_getEmployeeDetail_netIncomeCalculation
**Purpose**: Verify net income calculation accuracy  
**Given**: Employee with known salary, bonus, commission (000020)  
**When**: Calling getEmployeeDetail()  
**Then**: Net income = salary + bonus + commission  

### getDeptDetail Tests

#### test_getDeptDetail_found
**Purpose**: Verify successful department retrieval with valid ID  
**Given**: Valid department ID (A00)  
**When**: Calling getDeptDetail()  
**Then**: Returns found=true, correct name, location, total salaries  

#### test_getDeptDetail_notFound
**Purpose**: Verify handling of non-existent department  
**Given**: Invalid department ID (Z99)  
**When**: Calling getDeptDetail()  
**Then**: Returns found=false  

#### test_getDeptDetail_singleEmployee
**Purpose**: Verify salary calculation for single-employee department  
**Given**: Department with one employee (B01)  
**When**: Calling getDeptDetail()  
**Then**: Total salaries equals single employee's net income  

#### test_getDeptDetail_locationHandling
**Purpose**: Verify location field retrieval and trimming  
**Given**: Department with known location (B01)  
**When**: Calling getDeptDetail()  
**Then**: Location correctly retrieved and trimmed  

#### test_getDeptDetail_nameFormatting
**Purpose**: Verify department name trimming  
**Given**: Department with name (B01)  
**When**: Calling getDeptDetail()  
**Then**: Name properly trimmed without trailing spaces  

### Integration Tests

#### test_integration_employeeAndDepartment
**Purpose**: Verify employee-department relationship integrity  
**Given**: Employee in a department (000010 in A00)  
**When**: Retrieving both employee and department details  
**Then**: Both found, department total includes employee net income  

## Configuration

### testing.json

The `testing.json` file configures the IBM i Testing extension:

```json
{
    "RPGUnit": {
        "RUCRTRPG": {
            "tgtCcsid": 37,
            "dbgView": "*SOURCE",
            "cOption": ["*EVENTF"]
        }
    },
    "tests": [
        {
            "name": "Employee Detail Module Tests",
            "program": "EMPDETT",
            "library": "CMPSYS"
        }
    ]
}
```

**Configuration Options**:
- `tgtCcsid`: Target CCSID (37 = US English EBCDIC)
- `dbgView`: Debug view (*SOURCE for source-level debugging)
- `cOption`: Compiler options (*EVENTF for event file generation)

## Best Practices

### Test Naming Convention
- Prefix: `test_`
- Format: `test_<procedureName>_<scenario>`
- Examples: `test_getEmployeeDetail_found`, `test_getDeptDetail_notFound`

### Test Structure (Given-When-Then)
```rpgle
dcl-proc test_example export;
  dcl-pi *n extproc(*dclcase) end-pi;
  
  // Given: Setup test conditions
  empno = '000010';
  
  // When: Execute the code under test
  actual = getEmployeeDetail(empno);
  
  // Then: Assert expected results
  iEqual(*on : actual.found : 'Employee should be found');
end-proc;
```

### Assertion Methods
- `iEqual()`: Compare indicators (boolean)
- `aEqual()`: Compare alphanumeric strings
- `assert()`: General boolean assertion
- `fail()`: Explicitly fail with message

### Test Data Management
- Use constants for test IDs
- Clean up data in `tearDownSuite`
- Handle duplicate key errors gracefully (SQLCODE -803)
- Use realistic but distinct test data

## Troubleshooting

### Common Issues

#### Test Program Not Found
**Error**: "Program EMPDETT not found in library CMPSYS"  
**Solution**: Build the test program first:
```bash
makei compile -f qtestsrc/empdett.test.sqlrpgle
```

#### SQL Errors During Setup
**Error**: "Failed to insert employee test data"  
**Solution**: Check that tables exist and have correct structure:
```sql
SELECT * FROM QSYS2.SYSTABLES 
WHERE TABLE_SCHEMA = 'CMPSYS' 
  AND TABLE_NAME IN ('EMPLOYEE', 'DEPARTMENT');
```

#### Binding Errors
**Error**: "Symbol GETEMPLOYEEDETAIL not found"  
**Solution**: Ensure empdet service program is built and in APP binding directory:
```bash
makei compile -f qrpglesrc/empdet.sqlrpgle
```

#### Test Data Conflicts
**Error**: "Duplicate key value"  
**Solution**: Clean up test data manually:
```sql
DELETE FROM EMPLOYEE WHERE EMPNO IN ('000010', '000020', '200120');
DELETE FROM DEPARTMENT WHERE DEPTNO IN ('A00', 'B01');
```

## Continuous Integration

### Jenkins Pipeline Example

```groovy
pipeline {
    agent any
    stages {
        stage('Build') {
            steps {
                sh 'makei build'
            }
        }
        stage('Test') {
            steps {
                sh 'makei compile -f qtestsrc/empdett.test.sqlrpgle'
                sh 'system "RUCALLTST CMPSYS/EMPDETT"'
            }
        }
    }
    post {
        always {
            junit 'test-results/*.xml'
        }
    }
}
```

## Future Enhancements

### Planned Test Coverage
- [ ] Test null value handling in calculations
- [ ] Test boundary conditions (max salary, long names)
- [ ] Test concurrent access scenarios
- [ ] Performance tests for large datasets
- [ ] Test error handling for SQL failures

### Additional Test Suites
- [ ] `depts.test.sqlrpgle` - Department program tests
- [ ] `employees.test.sqlrpgle` - Employee program tests
- [ ] `newemp.test.sqlrpgle` - New employee program tests

## References

- [RPGUnit Documentation](http://rpgunit.sourceforge.net/)
- [IBM i Testing Extension](https://marketplace.visualstudio.com/items?itemName=HalcyonTechLtd.vscode-ibmi-testing)
- [IBM i Unit Testing Best Practices](https://www.ibm.com/support/pages/rpg-unit-testing)
- [Project Architecture](../architecture.md)

## Contributing

When adding new tests:
1. Follow the naming convention
2. Use Given-When-Then structure
3. Add descriptive comments
4. Update this README with new test cases
5. Ensure tests are independent and repeatable
6. Clean up test data properly

## License

Same as parent project.