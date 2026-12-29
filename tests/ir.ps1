$fixtures = @(
    ':m 1 [ ] 0 ;',
    ':m 1 2 < ;',
    ':m 1 2 < 3 + ;',
    ':m 0 1 = [ a . ] 0 ;',
    ':m 0 1 = [ 1 A ] a ;',
    ':m 0 A 1 2 < A 0 ;',
    ':m 0 ? ;',
    ':m 0 9 ! 0 ;',
    ':m ( 1 | ) 0 ;',
    ':m 2 A ( a 0 > | a 1 - A ) @m ;',
    ':m 0 ; :a 0 1 = . 0 ;'
)
foreach ($ir in $fixtures) {
    $r = Invoke-ElnBinary "$bin/verify.exe" ($encoding.GetBytes($ir))
    if ($r.Code -ne 1 -or $r.Diagnostic.Trim() -ne 'E201') { throw "Invalid IR accepted $ir" }
}
