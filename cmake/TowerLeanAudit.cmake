# Only process and file transport lives here. The Tower exporter emits
# the theorem, the rejected alternative and the Lean axiom query.
set(inputs "${ROOT}/examples/proofs/swap.tower")
set(expected "'${THEOREM}' does not depend on any axioms")
if(THEOREM STREQUAL "triangle_formula")
  set(inputs "${ROOT}/examples/proofs/hol.tower" "${ROOT}/examples/proofs/triangle.tower")
elseif(THEOREM STREQUAL "program_slots")
  set(inputs --slots "${ROOT}/examples/stronghold_counter.tower" counter)
elseif(THEOREM STREQUAL "row_safe")
  set(inputs --row-policy)
elseif(THEOREM STREQUAL "four_parts")
  set(inputs "${ROOT}/examples/proofs/temporal.tower")
  # UInt64 operations and the standard library data structures used by
  # the executable semantics bring in these three Lean dependencies.
  set(axioms "depends on axioms: [propext, Classical.choice, Quot.sound]")
  set(expected "'four_parts' ${axioms}\n'next_revision' ${axioms}\n'atomic_publication' ${axioms}")
endif()
set(module "${THEOREM}")
set(mutations --mutations)
if(EXPORT_SOURCE)
  set(module "export_${EXPORT_NAME}")
  set(inputs --replay-entry "${EXPORT_SOURCE}")
  set(borrow_rules ScopedArg.resolves ScopedArg.safeCall ScopedArg.stale ScopedArg.confined)
  set(reader_rules Compute.heldAcross Compute.finishes Compute.opened Compute.call
    PrivateRead.placed PrivateRead.matchesBody PrivateRead.selected PrivateRead.continued
    Writer.unavailable Writer.maintained Writer.safe Writer.matchesAction Writer.selected Writer.isolated
    WriteInterval.present WriteInterval.prefixes WriteInterval.protectedDuring WriteInterval.unshadowed WriteInterval.checked
    HeldTogether.transfer HeldTogether.during CopyRule.bindings CopyRule.splitSetup CopyRule.distinct
    CopyRule.outsideFrame CopyRule.protectedSource
    BorrowedBody.progressWrite BorrowedBody.progressLocal BorrowedBody.progressBorrow
    Adjust.calculated Adjust.saved Adjust.outsideFrame Adjust.correct AdjustImage.sameCode AdjustImage.selected
    CopyRule.neverRebound CopyRule.correct CopyImage.matchesBody CopyImage.selected
    BorrowedBody.stored BorrowedBody.progressAdjust BorrowedBody.progressTransfer BorrowedBody.loanKind
    BorrowedBody.soleWriter BorrowedBody.pending
    BorrowedBody.finalSafe BorrowedBody.finishes BorrowedBody.clean BorrowedBody.whole
    TopLevel.called TopLevel.output TopLevel.executed)
  set(call_rules ${reader_rules})
  list(APPEND reader_rules TopLevel.complete TopLevel.uniqueReport
    TopLevel.checkedPrograms TopLevel.agreesWithFoundation
    TopLevel.observedSafe TopLevel.uniqueObservation TopLevel.checkedAccesses
    ReaderOrigin.fromDecl ReaderOrigin.one ReaderOrigin.aligned ReaderOrigin.checkedSites
    ReaderOrigin.checkedCaller ReaderOrigin.fixed ReaderOrigin.emitted ReaderOrigin.consistent ReaderOrigin.admissions
    WriteOrigin.fromStep WriteOrigin.active WriteOrigin.intervals WriteOrigin.parameterLive
    WriteOrigin.complete WriteOrigin.excludes WriteOrigin.admissions WriteOrigin.uniform WriteOrigin.uniformAdmissions
    BindingStack.resolved BindingStack.positions BindingStack.decision BindingStack.exact
    BindingStack.accepted BindingStack.follow BindingStack.caller BindingStack.excludes BindingStack.admissions
    Targets.get Targets.copied Targets.inferred Targets.value Targets.acceptDecl Targets.acceptStep Targets.start
    Targets.resolved Targets.reader Targets.writer Targets.agreement Targets.chain Targets.selected
    Targets.iffRows Targets.all Targets.admissions
    FromCode.identity FromCode.rhs FromCode.declaration FromCode.table FromCode.silent FromCode.calls
    FromCode.instructions FromCode.compatible FromCode.entry FromCode.selected
    FromCode.independent FromCode.evidence FromCode.admissions
    NamedLoans.key NamedLoans.binding NamedLoans.names NamedLoans.sameKey
    NamedLoans.extended NamedLoans.checked NamedLoans.exact NamedLoans.group
    NamedLoans.agrees NamedLoans.readOnly NamedLoans.excludes NamedLoans.conflict
    NamedLoans.present NamedLoans.during NamedLoans.joined NamedLoans.onlyReads
    NamedLoans.declared NamedLoans.freed NamedLoans.separate NamedLoans.temporaries
    NamedLoans.frame NamedLoans.opening NamedLoans.suspend NamedLoans.solo
    NamedLoans.acrossRead NamedLoans.acrossWrite NamedLoans.acrossStore NamedLoans.forStep
    NamedLoans.sequence NamedLoans.all NamedLoans.applies NamedLoans.admissions)
  if(EXPORT_NAME STREQUAL "reuse" OR EXPORT_NAME STREQUAL "stronghold_score" OR
      EXPORT_NAME STREQUAL "stronghold_reset" OR EXPORT_NAME STREQUAL "stronghold_increment" OR
      EXPORT_NAME STREQUAL "stronghold_copy" OR EXPORT_NAME STREQUAL "stronghold_shared" OR
      EXPORT_NAME STREQUAL "stronghold_round")
    set(mutations)
    set(inputs --borrowed "${EXPORT_SOURCE}")
    set(THEOREM ${borrow_rules} ${reader_rules})
    if(EXPORT_NAME STREQUAL "stronghold_copy")
      set(mutations --mutations)
      list(APPEND THEOREM BindingStack.controls Targets.changed FromCode.altered NamedLoans.controls)
    elseif(EXPORT_NAME STREQUAL "stronghold_shared" OR EXPORT_NAME STREQUAL "stronghold_round")
      set(mutations --mutations)
      set(THEOREM ${borrow_rules} ${call_rules}
        ReaderOrigin.fromDecl ReaderOrigin.one WriteOrigin.fromStep WriteOrigin.active
        BindingStack.resolved BindingStack.positions BindingStack.decision BindingStack.exact
        Targets.get Targets.copied Targets.inferred Targets.value Targets.acceptDecl Targets.acceptStep
        Targets.start Targets.resolved Targets.reader Targets.writer Targets.agreement
        FromCode.identity FromCode.rhs FromCode.declaration FromCode.table FromCode.silent FromCode.calls
        NamedLoans.key NamedLoans.binding NamedLoans.names NamedLoans.sameKey
        NamedLoans.extended NamedLoans.checked NamedLoans.exact NamedLoans.group
        NamedLoans.agrees NamedLoans.readOnly NamedLoans.excludes NamedLoans.conflict
        NamedLoans.present NamedLoans.during NamedLoans.joined NamedLoans.onlyReads
        NamedLoans.declared NamedLoans.freed NamedLoans.separate NamedLoans.temporaries
        ArgumentList.observe ArgumentList.setupAll ArgumentList.apartLast ArgumentList.kept
        ArgumentList.stableReads ArgumentList.order ArgumentList.planned ArgumentList.allShared
        ArgumentList.inferred SharedRead.distinct SharedRead.phase SharedRead.enter
        SharedRead.active SharedRead.keepQuiet SharedRead.call SharedRead.selected SharedRead.released
        SharedRead.advanceOne SharedRead.finish SharedRead.allInputs SharedRead.verified
        SharedRead.bothWidths SharedCode.step SharedCode.distance SharedCode.positionOK
        SharedCode.paired SharedCode.extendLists SharedCode.steps SharedCode.fromImage
        SharedCode.independent SharedCode.checkedWidths CallerTrace.append CallerTrace.visible
        CallerTrace.observed CallerTrace.operands CallerTrace.retired CallerTrace.localStorage
        CallerTrace.evaluate CallerTrace.ordinary CallerTrace.both CallerTrace.actions
        CallerTrace.accessLog CallerTrace.acceptsReport CallerTrace.complete CallerTrace.unique
        CallerTrace.equivalence CallerTrace.decideForAll CallerTrace.selectedWidths
        CallerAccess.push CallerAccess.foundPointer CallerAccess.resolve CallerAccess.ordinaryNames
        CallerAccess.nextNames CallerAccess.present CallerAccess.sameDecision CallerAccess.groups
        CallerAccess.location CallerAccess.checkAt CallerAccess.stateAt
        CallerAccess.deterministic CallerAccess.permission
        PairAdmission.truth PairAdmission.sameDecision PairAdmission.agrees PairAdmission.exact
        PairAdmission.selectedPair PairAdmission.current PairAdmission.scanned PairAdmission.accepted PairAdmission.protectedPair
        PairAdmission.inside PairAdmission.beforeReturn PairAdmission.everyInput
        LiveVectors.samePrefix LiveVectors.newest LiveVectors.older LiveVectors.search LiveVectors.lookup
        LiveVectors.source LiveVectors.initializer LiveVectors.declaration LiveVectors.sequence LiveVectors.constructed
        LiveVectors.same LiveVectors.offsets LiveVectors.checked LiveVectors.exact LiveVectors.found
        LiveVectors.everyPair LiveVectors.observed
        LiveVectors.erase LiveVectors.orderedRows LiveVectors.positive LiveVectors.currentRow LiveVectors.past
        LiveVectors.covers LiveVectors.extension LiveVectors.targetAt LiveVectors.pairRow LiveVectors.distinct
        LiveVectors.identify LiveVectors.entries LiveVectors.allRows LiveVectors.licensed LiveVectors.justify LiveVectors.bothWidths
        SharedRead.controls CallerAccess.examples PairAdmission.examples LiveVectors.examples)
      if(EXPORT_NAME STREQUAL "stronghold_round")
        list(APPEND inputs --branches "${ROOT}/examples/proofs/stronghold_access/choose_high.tower"
          "${ROOT}/examples/proofs/stronghold_access/choose_low.tower")
        list(APPEND THEOREM
          LiveVectors.Join.prefixSelf LiveVectors.Join.chain LiveVectors.Join.pushed LiveVectors.Join.popped
          LiveVectors.Join.bounded LiveVectors.Join.sameIndex LiveVectors.Join.sameRead LiveVectors.Join.sameTarget
          LiveVectors.Join.sameDecision LiveVectors.Join.sameResolution LiveVectors.Join.extendsLive LiveVectors.Join.samePush
          LiveVectors.Join.sameInitial LiveVectors.Join.closed LiveVectors.Join.sameWalk LiveVectors.Join.flip
          LiveVectors.Join.joined LiveVectors.Join.separate LiveVectors.Join.after LiveVectors.Join.permission
          LiveVectors.Join.crossArm LiveVectors.Join.stale LiveVectors.Join.expired LiveVectors.Join.restored LiveVectors.Join.reused
          LiveVectors.Join.Arm.bindingStep LiveVectors.Join.Arm.grow LiveVectors.Join.Arm.appendSlots LiveVectors.Join.Arm.execute
          LiveVectors.Join.Arm.cleanup LiveVectors.Join.Arm.permissions LiveVectors.Join.Arm.alternatives
          LiveVectors.Join.Arm.continueAt LiveVectors.Join.Arm.both LiveVectors.Join.Arm.allArguments
          LiveVectors.Join.Arm.matched LiveVectors.Join.Arm.verified LiveVectors.Join.Arm.paths LiveVectors.Join.Arm.rejected)
      else()
        list(APPEND THEOREM
          Setup.start32 Setup.start64 Setup.both
          TailRead.load TailRead.rejectAlias TailRead.rejectWrite TailRead.rejectEqual
          Relay.receive Relay.bridge
          ReturnLoan.inferred ReturnLoan.unique ReturnLoan.protect ReturnLoan.finish
          Example.exampleSafe Example.small Example.large Example.rangeConflict
          Example.unavailable Example.verified
          ReturnSite.exactBody ReturnSite.matchesCall ReturnSite.checked ReturnSite.controls
          TableProbe.fixed TableProbe.at32 TableProbe.at64
          ScalarBoundary.plainDestination ScalarBoundary.directResult ScalarBoundary.formalList
          ScalarBoundary.plainDefinition ScalarBoundary.admittedFormals ScalarBoundary.fixedHelper)
      endif()
    endif()
    set(expected "")
    foreach(name IN LISTS THEOREM)
      list(APPEND expected "'${name}' does not depend on any axioms")
    endforeach()
    list(JOIN expected "\n" expected)
  elseif(EXPORT_NAME STREQUAL "stronghold_arithmetic")
    list(APPEND inputs score)
  elseif(EXPORT_NAME STREQUAL "stronghold_callback")
    list(APPEND inputs callback)
  elseif(EXPORT_NAME STREQUAL "stronghold_recursive")
    list(APPEND inputs recursive-sum)
  elseif(EXPORT_NAME STREQUAL "stronghold_aliases")
    list(APPEND inputs aliases)
    foreach(root IN ITEMS SavedAlias.sameObject SavedAlias.enters SavedAlias.leaves
        SavedAlias.sharing CopyAudit.independent CopyAudit.invoked ReadCases.controls)
      list(APPEND THEOREM ${root})
      string(APPEND expected "\n'${root}' does not depend on any axioms")
    endforeach()
  elseif(EXPORT_NAME STREQUAL "stronghold_void_saved_nested")
    list(APPEND inputs borrows)
    list(APPEND THEOREM program_borrows)
    string(APPEND expected "\n'program_borrows' does not depend on any axioms")
  elseif(EXPORT_NAME STREQUAL "stronghold_local_address" OR EXPORT_NAME STREQUAL "repeated" OR EXPORT_NAME STREQUAL "tally"
      OR EXPORT_NAME STREQUAL "via_name" OR EXPORT_NAME STREQUAL "imported" OR EXPORT_NAME STREQUAL "scoped_calls"
      OR EXPORT_NAME STREQUAL "mixed" OR EXPORT_NAME STREQUAL "saved" OR EXPORT_NAME STREQUAL "branch")
    set(mutations)
    if(EXPORT_NAME STREQUAL "tally")
      set(inputs --all-roots "${EXPORT_SOURCE}" tally "${ROOT}/examples/stronghold_borrow.tower")
      set(roots Reentrant.allTallyInputs Reentrant.rejectedFrames tallyCopies InferAccess.changed InferAccess.tested
        ${borrow_rules} ScopedArg.checked ${reader_rules} TopLevel.changedReports TopLevel.answers)
    elseif(EXPORT_NAME STREQUAL "via_name")
      set(inputs --all-roots "${EXPORT_SOURCE}")
      set(roots)
    elseif(EXPORT_NAME STREQUAL "repeated")
      set(inputs --all-roots "${EXPORT_SOURCE}" repeated)
      set(roots OrderedAccess.routesComplete OrderedAccess.inOrder OrderedAccess.rejectsOtherOrders)
    elseif(EXPORT_NAME STREQUAL "imported")
      set(inputs --all-roots "${EXPORT_SOURCE}" team)
      set(roots NestedAccess.teamRuns)
    elseif(EXPORT_NAME STREQUAL "scoped_calls" OR EXPORT_NAME STREQUAL "mixed" OR EXPORT_NAME STREQUAL "saved" OR EXPORT_NAME STREQUAL "branch")
      set(caller total_after_two_calls)
      if(EXPORT_NAME STREQUAL "mixed" OR EXPORT_NAME STREQUAL "saved" OR EXPORT_NAME STREQUAL "branch")
        set(caller total)
      endif()
      set(inputs --all-roots "${EXPORT_SOURCE}" call-chain "${caller}")
      set(roots Relay.copyAt Caller.Kept.cross Caller.hostReturn Caller.callsInOrder Caller.stable Caller.correctLinks)
    else()
      set(inputs --all-roots "${EXPORT_SOURCE}" count-pair)
      set(roots CounterCheck.lifetimeControls pairVisits pairReturnsAndCleansUp)
    endif()
    list(PREPEND roots Restart.oneReport Restart.bothLayouts CopyRights.proved
      InferAccess.exactReport InferAccess.certified InferAccess.both)
    list(APPEND THEOREM ${roots})
    foreach(root IN LISTS roots)
      string(APPEND expected "\n'${root}' does not depend on any axioms")
    endforeach()
  elseif(EXPORT_NAME STREQUAL "stronghold_box_office")
    set(inputs --all-roots "${EXPORT_SOURCE}" box-office)
  elseif(EXPORT_NAME STREQUAL "stronghold_rides")
    set(inputs --all-roots "${EXPORT_SOURCE}" rides)
  elseif(EXPORT_NAME STREQUAL "stronghold_parcel")
    set(inputs --all-roots "${EXPORT_SOURCE}" parcel)
  elseif(EXPORT_NAME STREQUAL "stronghold_seats")
    set(inputs --all-roots "${EXPORT_SOURCE}" seats)
  elseif(EXPORT_NAME STREQUAL "stronghold_tickets")
    set(inputs --all-roots "${EXPORT_SOURCE}" tickets)
  elseif(EXPORT_NAME STREQUAL "stronghold_admission")
    set(inputs --all-roots "${EXPORT_SOURCE}" admission)
  elseif(EXPORT_NAME STREQUAL "stronghold_fees")
    set(inputs --all-roots "${EXPORT_SOURCE}" fees)
  elseif(EXPORT_NAME STREQUAL "stronghold_counter")
    set(inputs --closed-entry "${EXPORT_SOURCE}" counter)
  elseif(EXPORT_NAME STREQUAL "stronghold_calls" OR EXPORT_NAME STREQUAL "stronghold_routes"
      OR EXPORT_NAME STREQUAL "stronghold_receipt" OR EXPORT_NAME STREQUAL "stronghold_control")
    set(mutations)
    set(inputs --closed-entry "${EXPORT_SOURCE}")
  elseif(EXPORT_NAME STREQUAL "stronghold_unsigned")
    list(APPEND inputs tick)
  elseif(EXPORT_NAME STREQUAL "stronghold_conversion")
    list(APPEND inputs conversion)
  elseif(EXPORT_NAME STREQUAL "stronghold_range_error")
    set(inputs --progress "${EXPORT_SOURCE}" range-error)
  elseif(EXPORT_NAME STREQUAL "stronghold_void" OR EXPORT_NAME STREQUAL "stronghold_void_nested"
      OR EXPORT_NAME STREQUAL "stronghold_void_saved_branch_nested")
    set(inputs --progress "${EXPORT_SOURCE}")
  endif()
elseif(SLOT_SOURCE)
  set(module "control_slots")
  set(inputs --slots "${SLOT_SOURCE}" control)
elseif(HEAP_SOURCE OR INFER_SOURCE OR RECORD_ENTRY)
  set(THEOREM scalarAccounts silentRelease stepAccounts allAccesses claimsExactly
    scheduleAccounts uniqueUses projectedUses claimsEqual verifiedUses
    reservedUse lifetimeProtected inferSound allDemands inferenceSafe
    pairsComplete onlyReserved lifetimeComplete inferComplete noOtherLoans
    allOriginated checkedLoans
    Indexed.positive Indexed.ordered Indexed.distinct Indexed.permission Indexed.throughCopy
    Indexed.sameRead Indexed.untouched Indexed.readDecision Indexed.effect Indexed.preserves
    Indexed.stores Indexed.locate Indexed.unique Indexed.pairs Indexed.atBoundary
    uniqueOffset elementChain copiedFrom boundClaims trackedProgram
    heapPreservation heapProgress readySite checkedPrefixes
    HistoryBytes.prefixValid HistoryBytes.liveSourceBlock HistoryBytes.initializedOrigin
    HistoryBytes.storedByte HistoryBytes.exactOrigin HistoryBytes.freshClears
    HistoryBytes.placed HistoryBytes.renewed HistoryBytes.mintStep
    HistoryBytes.newIdentity HistoryBytes.survives HistoryBytes.blockBirth
    HistoryBytes.accessBirth HistoryBytes.markLast HistoryBytes.oneIssue
    HistoryBytes.reachedPrefix HistoryBytes.historySources HistoryBytes.auditedOrigins
    BorrowRanges.unpackList BorrowRanges.startsAfter
    BorrowRanges.separated BorrowRanges.fitsBlock
    BorrowRanges.borrowed BorrowRanges.appendEmpty
    BorrowRanges.addOffset BorrowRanges.loanFits
    BorrowRanges.writeOutsideLoan BorrowRanges.eventOutsideLoan
    BorrowRanges.joinActions
    returnAppend grantReverse pushGrant popGrant orderControls
    scanReverse checkGrants checkRetirement vectorDecision vectorControls
    BorrowRanges.originThrough BorrowRanges.originAtUse
    BorrowRanges.disjointOrShared BorrowRanges.eventKept
    BorrowRanges.clearToRetire
    readMissing sameGrant
    BorrowRanges.grantMember BorrowRanges.grantSubset
    BorrowRanges.countReturn BorrowRanges.returnPresent
    BorrowRanges.matchReturn BorrowRanges.initializedGrant
    BorrowRanges.permissionsComplete BorrowRanges.permissionExact
    BorrowRanges.vectorExact BorrowRanges.programPermissions
    BorrowRanges.outstandingRows
    BorrowRanges.lifetimeAfter BorrowRanges.lifetimeReach
    BorrowRanges.trackedDemands BorrowRanges.matchingDemands
    BorrowRanges.demandAt BorrowRanges.competitors
    BorrowRanges.singleRange BorrowRanges.competingUse
    BorrowRanges.firstDemand BorrowRanges.demandRow
    BorrowRanges.onlyTheirWrites BorrowRanges.rowsCount
    BorrowRanges.protectInferred BorrowRanges.priorBytes
    BorrowRanges.readAtCopy BorrowRanges.afterPrefix
    BorrowRanges.framePrefix BorrowRanges.beforeEvent
    BorrowRanges.beforeScalar BorrowRanges.sourceOfByte
    BorrowRanges.readSources BorrowRanges.reservedAfterCopy
    BorrowRanges.inferredCopies
    verifiedHeap consumesRebuild sameBlock sameBlocks sameState auditedEnd
    rebuildConsumes auditFinal sameEnd permissionEnd finishCode verifiedEnd)
  if(INFER_SOURCE OR RECORD_ENTRY)
    set(module "inferred${INFER_SUFFIX}")
    set(mutations)
    set(inputs --infer-heap "${INFER_SOURCE}")
    list(APPEND THEOREM inferred_heap)
    if(INFER_CONFLICT)
      set(mutations --mutations)
      list(APPEND inputs --conflict "${INFER_CONFLICT}")
      list(APPEND THEOREM conflictingPath32 conflictingPath64
        LoanReport.conflictByte LoanReport.singleClaim LoanReport.findUse LoanReport.siteBinding
        CopyConflict.protectedAt CopyConflict.earlier CopyConflict.member
        CopyConflict.notProtected CopyConflict.rejects CopyConflict.verified
        CopyConflict.certified CopyConflict.example32 CopyConflict.example64
        CopyConflict.boundaryClaims CopyConflict.absolute CopyConflict.claimDrop
        CopyConflict.nextRow CopyConflict.accessIndex CopyConflict.rowMember
        CopyConflict.picked CopyConflict.firstByte CopyConflict.realized CopyConflict.sharedByte
        CopyConflict.byte32 CopyConflict.byte64)
    endif()
    if(TRANSFER_SOURCE OR RECORD_ENTRY)
      list(APPEND inputs --guard "${TRANSFER_SOURCE}")
      list(APPEND THEOREM
        ElementCopy.modBridge ElementCopy.divBridge ElementCopy.modFuel ElementCopy.cancelOffset
        ElementCopy.shiftRemainder ElementCopy.alignedStep ElementCopy.parts ElementCopy.unpack
        ElementCopy.lower ElementCopy.upper ElementCopy.below ElementCopy.quotient
        ElementCopy.unit ElementCopy.group ElementCopy.nested ElementCopy.saturate
        ElementCopy.digits ElementCopy.roundTrip ElementCopy.index ElementCopy.exactCheck
        ElementCopy.permits ElementCopy.sameArray ElementCopy.value ElementCopy.other
        ElementCopy.again ElementCopy.failure ElementCopy.copyOne ElementCopy.success
        ElementCopy.total ElementCopy.widths ElementCopy.subtract ElementCopy.remainder
        ElementCopy.fits ElementCopy.inside)
      list(TRANSFORM THEOREM PREPEND "Cells.")
      list(APPEND THEOREM program_slots Restart.oneReport Restart.bothLayouts CopyRights.proved
        InferAccess.exactReport InferAccess.certified InferAccess.both
        TransferGuard.agrees GuardExecution.delivered GuardExecution.onBoth GuardExecution.fromBindings
        GuardExecution.load GuardExecution.literal GuardExecution.compare GuardExecution.more
        GuardExecution.continued GuardExecution.stored GuardExecution.push GuardExecution.plain
        GuardExecution.branch GuardExecution.finish GuardExecution.group GuardExecution.testOrder
        GuardExecution.runGuard GuardExecution.entered GuardExecution.small GuardExecution.large
        GuardExecution.applyRule GuardExecution.guardedTransfer
        GuardExecution.repeated GuardExecution.anyRequests)
      if(OWNER_SOURCE OR RECORD_ENTRY)
        list(APPEND inputs --owner "${OWNER_SOURCE}" score)
        list(APPEND THEOREM
          LifetimeOfArray.removed LifetimeOfArray.neverAgain LifetimeOfArray.noAccess
          LifetimeOfArray.noOwner LifetimeOfArray.noRelease LifetimeOfArray.afterLifetime
          LifetimeOfArray.installed LifetimeOfArray.equalTag LifetimeOfArray.selected
          LifetimeOfArray.lookup LifetimeOfArray.allocation LifetimeOfArray.uninitialized
          LifetimeOfArray.compose LifetimeOfArray.extendLength LifetimeOfArray.prefixFilled
          LifetimeOfArray.initialized LifetimeOfArray.sameHeap LifetimeOfArray.allSteps
          LifetimeOfArray.owner LifetimeOfArray.onTargets LifetimeOfArray.exampleOf
          LifetimeOfArray.compilerEvents LifetimeOfArray.controls
          LifetimeOfArray.unpackList LifetimeOfArray.packList LifetimeOfArray.apartHead
          LifetimeOfArray.separateList LifetimeOfArray.emptyHead LifetimeOfArray.validAfterMark
          LifetimeOfArray.validAfterMerge LifetimeOfArray.matched LifetimeOfArray.noMatch
          LifetimeOfArray.uniqueMatch LifetimeOfArray.target LifetimeOfArray.releaseWorks
          LifetimeOfArray.automatic LifetimeOfArray.bothTargets LifetimeOfArray.adjacent
          LifetimeOfArray.discover LifetimeOfArray.grantable LifetimeOfArray.returnTop
          LifetimeOfArray.pair LifetimeOfArray.requestPlan LifetimeOfArray.regroup
          LifetimeOfArray.afterFill LifetimeOfArray.fillPlan
          LifetimeOfArray.releasePlan LifetimeOfArray.verifiedPlan
          LifetimeOfArray.scheduled LifetimeOfArray.certified LifetimeOfArray.forBoth
          LifetimeOfArray.noEarlyRelease LifetimeOfArray.noEarlyWrite LifetimeOfArray.checkBoth
          ArrayReads.staysIn ArrayReads.one ArrayReads.sequence ArrayReads.readBack
          ArrayReads.always Guest.sameEffect Guest.samePermission Guest.sameRun Guest.connect
          OwnerInput.perSite OwnerInput.mapped OwnerInput.checkedArguments OwnerInput.verified
          OwnerInput.fits OwnerInput.fromCompiler OwnerInput.completeSites OwnerInput.denied
          OwnerInput.branchValue OwnerInput.nullReturn OwnerInput.nonzero OwnerInput.allocated
          OwnerInput.onBoth OwnerInput.rejectedBranches OwnerInput.controls
          OwnerInput.missing OwnerInput.disjointSlots OwnerInput.operands
          OwnerInput.uniqueCode OwnerInput.changedCode OwnerInput.instructions
          OwnerInput.initialValues OwnerInput.checkedProgram OwnerInput.checkedOwner
          OwnerInput.bindingControls)
        if(ARRAY_FUNCTION OR RECORD_ENTRY)
          list(APPEND inputs --array-entry "${ARRAY_FUNCTION}")
          list(APPEND THEOREM
            OwnerInput.Runtime.supplied OwnerInput.Runtime.specialize OwnerInput.Runtime.allCalls
            OwnerInput.Runtime.position OwnerInput.Runtime.disjoint OwnerInput.Runtime.stillSupplied
            OwnerInput.Runtime.preserved OwnerInput.Runtime.sameIndex OwnerInput.Runtime.projected
            OwnerInput.Runtime.forBoth OwnerInput.Runtime.enterUnchanged OwnerInput.Runtime.observeAll
            OwnerInput.Runtime.projectedReads OwnerInput.Runtime.readsBoth OwnerInput.Runtime.contents
            OwnerInput.Runtime.observedValue OwnerInput.Runtime.altered
            OwnerInput.Runtime.Effects.targets OwnerInput.Runtime.Effects.confined
            OwnerInput.Runtime.Effects.proven OwnerInput.Runtime.Effects.checkedBoth
            OwnerInput.Runtime.Effects.rejected OwnerInput.Runtime.Returned.here
            OwnerInput.Runtime.Returned.away OwnerInput.Runtime.Returned.evaluate
            OwnerInput.Runtime.Returned.skipped OwnerInput.Runtime.Returned.removeBefore
            OwnerInput.Runtime.Returned.fromCode OwnerInput.Runtime.Returned.fromBoth
            OwnerInput.Runtime.Returned.heapValue OwnerInput.Runtime.Returned.concatCount
            OwnerInput.Runtime.Returned.mapCount OwnerInput.Runtime.Returned.sameResult
            OwnerInput.Runtime.Returned.complete OwnerInput.Runtime.Returned.both
            OwnerInput.Runtime.Returned.edited
            OwnerInput.Runtime.StableOwner.first OwnerInput.Runtime.StableOwner.decision
            OwnerInput.Runtime.StableOwner.separate OwnerInput.Runtime.StableOwner.protectedSlot
            OwnerInput.Runtime.StableOwner.survives OwnerInput.Runtime.StableOwner.entire
            OwnerInput.Runtime.StableOwner.bothWidths OwnerInput.Runtime.StableOwner.changed
            OwnerInput.Runtime.Sequence.guards OwnerInput.Runtime.Sequence.space
            OwnerInput.Runtime.Sequence.save OwnerInput.Runtime.Sequence.keep
            OwnerInput.Runtime.Sequence.distinctAt OwnerInput.Runtime.Sequence.localBase
            OwnerInput.Runtime.Sequence.preserved OwnerInput.Runtime.Sequence.taken
            OwnerInput.Runtime.Sequence.guarded OwnerInput.Runtime.Sequence.sequence
            OwnerInput.Runtime.Sequence.fillPrefix OwnerInput.Runtime.Sequence.bindings
            OwnerInput.Runtime.Sequence.closes OwnerInput.Runtime.Sequence.bodyRows
            OwnerInput.Runtime.Sequence.noAllocation OwnerInput.Runtime.Sequence.allocatedRows
            OwnerInput.Runtime.Sequence.finalSlots
            OwnerInput.Runtime.Sequence.startsAfter OwnerInput.Runtime.Sequence.separated
            OwnerInput.Runtime.Sequence.localWrite OwnerInput.Runtime.Sequence.localFill
            OwnerInput.Runtime.Sequence.localCopies OwnerInput.Runtime.Sequence.callerBytes
            OwnerInput.Runtime.Sequence.sound
            OwnerInput.Runtime.Sequence.bothWidths OwnerInput.Runtime.Sequence.edited
            OwnerInput.Runtime.CallerLoans.pop OwnerInput.Runtime.CallerLoans.appendPairs
            OwnerInput.Runtime.CallerLoans.appendRetire OwnerInput.Runtime.CallerLoans.splice
            OwnerInput.Runtime.CallerLoans.borrowed OwnerInput.Runtime.CallerLoans.noConflict
            OwnerInput.Runtime.CallerLoans.plans OwnerInput.Runtime.CallerLoans.grants
            OwnerInput.Runtime.CallerLoans.chain OwnerInput.Runtime.CallerLoans.atIndex
            OwnerInput.Runtime.CallerLoans.fills OwnerInput.Runtime.CallerLoans.copyUses
            OwnerInput.Runtime.CallerLoans.through OwnerInput.Runtime.CallerLoans.allocates
            OwnerInput.Runtime.CallerLoans.localCall OwnerInput.Runtime.CallerLoans.composeCall
            OwnerInput.Runtime.CallerLoans.scopedAtBothWidths OwnerInput.Runtime.CallerLoans.resume
            OwnerInput.Runtime.CallerLoans.nest OwnerInput.Runtime.CallerLoans.returnAll
            OwnerInput.Runtime.CallerLoans.closeLoans OwnerInput.Runtime.CallerLoans.conflict
            OwnerInput.Runtime.CallerLoans.prematureRelease OwnerInput.Runtime.CallerLoans.behaviour
            OwnerInput.Runtime.Acquire.grantsChecked OwnerInput.Runtime.Acquire.legal
            OwnerInput.Runtime.Acquire.restore OwnerInput.Runtime.Acquire.whole
            OwnerInput.Runtime.Acquire.denied OwnerInput.Runtime.Acquire.fitsBlock
            OwnerInput.Runtime.Acquire.unchanged OwnerInput.Runtime.Acquire.retained
            OwnerInput.Runtime.Acquire.frameCall OwnerInput.Runtime.Acquire.unchangedHeap
            OwnerInput.Runtime.Acquire.checked OwnerInput.Runtime.Acquire.both
            OwnerInput.Runtime.Acquire.examples OwnerInput.Runtime.Slices.wholeFound
            OwnerInput.Runtime.Slices.found OwnerInput.Runtime.Slices.separate
            OwnerInput.Runtime.Slices.halves OwnerInput.Runtime.Slices.readyView
            OwnerInput.Runtime.Slices.grants OwnerInput.Runtime.Slices.second
            OwnerInput.Runtime.Slices.takeSide OwnerInput.Runtime.Slices.bounds
            OwnerInput.Runtime.Slices.write OwnerInput.Runtime.Slices.resumes
            OwnerInput.Runtime.Slices.rejoin OwnerInput.Runtime.Slices.run
            OwnerInput.Runtime.Slices.restore OwnerInput.Runtime.Slices.sound
            OwnerInput.Runtime.Slices.untouched OwnerInput.Runtime.Slices.controls
            OwnerInput.Runtime.SliceCalls.stillReady OwnerInput.Runtime.SliceCalls.resume
            OwnerInput.Runtime.SliceCalls.sound OwnerInput.Runtime.SliceCalls.both
            OwnerInput.Runtime.Reborrow.skip OwnerInput.Runtime.Reborrow.one
            OwnerInput.Runtime.Reborrow.check OwnerInput.Runtime.Reborrow.stack
            OwnerInput.Runtime.Reborrow.alone OwnerInput.Runtime.Reborrow.resume
            OwnerInput.Runtime.Reborrow.release OwnerInput.Runtime.Reborrow.borrowed
            OwnerInput.Runtime.Reborrow.targets OwnerInput.Runtime.Reborrow.stableWord
            OwnerInput.Runtime.Reborrow.stable OwnerInput.Runtime.Reborrow.regrant
            OwnerInput.Runtime.Reborrow.retaining OwnerInput.Runtime.Reborrow.both
            OwnerInput.Runtime.Reborrow.controls
            OwnerInput.Runtime.HeldElement.grant OwnerInput.Runtime.HeldElement.pair
            OwnerInput.Runtime.HeldElement.indices OwnerInput.Runtime.HeldElement.idleAfter
            OwnerInput.Runtime.HeldElement.decideAt OwnerInput.Runtime.HeldElement.unchanged
            OwnerInput.Runtime.HeldElement.checked OwnerInput.Runtime.HeldElement.controls
            OwnerInput.Runtime.ReturnedLoan.single
            OwnerInput.Runtime.ReturnedLoan.again OwnerInput.Runtime.ReturnedLoan.overlap
            OwnerInput.Runtime.ReturnedLoan.early OwnerInput.Runtime.ReturnedLoan.checked
            OwnerInput.Runtime.ReturnedLoan.connectedCalls OwnerInput.Runtime.ReturnedLoan.targets
            OwnerInput.Runtime.ReturnedLoan.controls
            OwnerInput.Runtime.Lent.index OwnerInput.Runtime.Lent.paramBase
            OwnerInput.Runtime.Lent.suppliedAt OwnerInput.Runtime.Lent.checked
            OwnerInput.Runtime.Lent.called OwnerInput.Runtime.Lent.agreed
            OwnerInput.Runtime.Lent.empty OwnerInput.Runtime.Lent.entered
            OwnerInput.Runtime.Lent.trimmed OwnerInput.Runtime.Lent.one
            OwnerInput.Runtime.Lent.performed OwnerInput.Runtime.Lent.repeated
            OwnerInput.Runtime.Lent.connected OwnerInput.Runtime.Lent.safeCall
            OwnerInput.Runtime.Initializer.contract32 OwnerInput.Runtime.Initializer.contract64
            OwnerInput.Runtime.Initializer.separate OwnerInput.Runtime.Initializer.extend
            OwnerInput.Runtime.Initializer.agree OwnerInput.Runtime.Initializer.arguments
            OwnerInput.Runtime.Initializer.frames OwnerInput.Runtime.Initializer.emptyScope
            OwnerInput.Runtime.Initializer.chain OwnerInput.Runtime.Initializer.capacity
            OwnerInput.Runtime.Initializer.elementFits OwnerInput.Runtime.Initializer.single
            OwnerInput.Runtime.Initializer.supplies OwnerInput.Runtime.Initializer.discoverWord
            OwnerInput.Runtime.Initializer.widened OwnerInput.Runtime.Initializer.useAgain
            OwnerInput.Runtime.Initializer.placed OwnerInput.Runtime.Initializer.retain
            OwnerInput.Runtime.Initializer.takeAddress OwnerInput.Runtime.Initializer.keepAddress
            OwnerInput.Runtime.Initializer.readEqual OwnerInput.Runtime.Initializer.answerEqual
            OwnerInput.Runtime.Initializer.assignEqual OwnerInput.Runtime.Initializer.declareEqual
            OwnerInput.Runtime.Initializer.conceal OwnerInput.Runtime.Initializer.resolves
            OwnerInput.Runtime.Initializer.loads OwnerInput.Runtime.Initializer.invocation
            OwnerInput.Runtime.Initializer.previousBytes OwnerInput.Runtime.Initializer.finished
            OwnerInput.Runtime.Initializer.direct OwnerInput.Runtime.Initializer.ordered
            OwnerInput.Runtime.Initializer.sound OwnerInput.Runtime.Initializer.across
            OwnerInput.Runtime.Initializer.bothEntries OwnerInput.Runtime.Initializer.restored
            Cells.StackBoundary.limits Cells.StackBoundary.source
            Cells.StackBoundary.initial Cells.StackBoundary.push
            Cells.StackBoundary.rest Cells.StackBoundary.position
            Cells.StackBoundary.install Cells.StackBoundary.resize
            Cells.StackBoundary.mark Cells.StackBoundary.merge
            Cells.StackBoundary.maximum Cells.StackBoundary.event
            Cells.StackBoundary.outside Cells.StackBoundary.eventBytes
            Cells.StackBoundary.scalarBytes Cells.StackBoundary.prefixKept
            Cells.StackBoundary.history Cells.StackBoundary.protect
            Cells.StackBoundary.placed Cells.StackBoundary.both
            Cells.StackBoundary.beginEntry Cells.StackBoundary.begins
            Cells.StackBoundary.controls
            OwnerInput.Runtime.Initializer.Scores.every OwnerInput.Runtime.Initializer.Scores.answers
            OwnerInput.Runtime.Initializer.Scores.result
            OwnerInput.Runtime.Initializer.outcomes OwnerInput.Runtime.Initializer.rejected
            OwnerInput.Runtime.Initializer.controls OwnerInput.Runtime.Initializer.padded
            Cells.Mounted.installs Cells.Mounted.reads
            Cells.Mounted.safe Cells.Mounted.scalar
            Cells.Mounted.event Cells.Mounted.safety
            Cells.Mounted.follow Cells.Mounted.replay
            Cells.Mounted.startFrom Cells.Mounted.entries
            OwnerInput.Runtime.Unified.source OwnerInput.Runtime.Unified.sources
            OwnerInput.Runtime.Unified.calls OwnerInput.Runtime.Unified.stored
            OwnerInput.Runtime.Unified.different OwnerInput.Runtime.Unified.newSlot
            OwnerInput.Runtime.Unified.overwrite OwnerInput.Runtime.Unified.survives
            OwnerInput.Runtime.Unified.inside OwnerInput.Runtime.Unified.preserve
            OwnerInput.Runtime.Unified.protectedEnd OwnerInput.Runtime.Unified.finish
            OwnerInput.Runtime.Unified.observed OwnerInput.Runtime.Unified.addressRead
            OwnerInput.Runtime.Unified.continued OwnerInput.Runtime.Unified.evaluator
            OwnerInput.Runtime.Unified.continueWith
            OwnerInput.Runtime.Unified.progress OwnerInput.Runtime.Unified.sound
            OwnerInput.Runtime.Unified.entries OwnerInput.Runtime.Unified.outcome
            OwnerInput.Runtime.Unified.answers OwnerInput.Runtime.Unified.controls
            OwnerInput.Runtime.Concrete.storedTogether OwnerInput.Runtime.Concrete.readTogether
            OwnerInput.Runtime.Concrete.tracks
            OwnerInput.Runtime.Concrete.paired OwnerInput.Runtime.Concrete.narrow
            OwnerInput.Runtime.Concrete.wide OwnerInput.Runtime.Concrete.controls
            OwnerInput.Runtime.ReadOrigin.write OwnerInput.Runtime.ReadOrigin.kept
            OwnerInput.Runtime.ReadOrigin.supplied OwnerInput.Runtime.ReadOrigin.grows
            OwnerInput.Runtime.ReadOrigin.pointer OwnerInput.Runtime.ReadOrigin.path
            OwnerInput.Runtime.ReadOrigin.headHeap OwnerInput.Runtime.ReadOrigin.headStore
            OwnerInput.Runtime.ReadOrigin.shape
            OwnerInput.Runtime.ReadOrigin.remains OwnerInput.Runtime.ReadOrigin.added
            OwnerInput.Runtime.ReadOrigin.loadSlot OwnerInput.Runtime.ReadOrigin.argumentsRead
            OwnerInput.Runtime.ReadOrigin.followPath
            OwnerInput.Runtime.ReadOrigin.record OwnerInput.Runtime.ReadOrigin.allReads
            OwnerInput.Runtime.ReadOrigin.acceptedReads OwnerInput.Runtime.ReadOrigin.bothWidths
            OwnerInput.Runtime.ReadOrigin.stale OwnerInput.Runtime.ReadOrigin.controls
            OwnerInput.Runtime.ReadOrigin.measured OwnerInput.Runtime.ReadOrigin.actualEntries)
          if(RECORD_ENTRY)
            # Require all the same general theorems and the observed run.
            # Only the guarded-transfer test supplies these other examples.
            set(module "recorded_entry")
            set(inputs --record-array-entry "${RECORD_ENTRY}")
            list(REMOVE_ITEM THEOREM
              Cells.inferred_heap Cells.ElementCopy.widths LifetimeOfArray.exampleOf
              LifetimeOfArray.compilerEvents LifetimeOfArray.controls LifetimeOfArray.checkBoth
              OwnerInput.fromCompiler OwnerInput.onBoth OwnerInput.rejectedBranches
              OwnerInput.controls OwnerInput.instructions OwnerInput.checkedOwner OwnerInput.bindingControls
              OwnerInput.Runtime.contents OwnerInput.Runtime.observedValue OwnerInput.Runtime.altered
              OwnerInput.Runtime.Effects.rejected OwnerInput.Runtime.Returned.edited
              OwnerInput.Runtime.StableOwner.changed OwnerInput.Runtime.Sequence.edited
              OwnerInput.Runtime.CallerLoans.behaviour OwnerInput.Runtime.Acquire.examples
              OwnerInput.Runtime.Initializer.Scores.every OwnerInput.Runtime.Initializer.Scores.answers
              OwnerInput.Runtime.Initializer.Scores.result OwnerInput.Runtime.Initializer.outcomes
              OwnerInput.Runtime.Initializer.rejected OwnerInput.Runtime.Initializer.controls
              OwnerInput.Runtime.Initializer.padded OwnerInput.Runtime.Unified.outcome
              OwnerInput.Runtime.Unified.answers OwnerInput.Runtime.Unified.controls
              OwnerInput.Runtime.Concrete.controls OwnerInput.Runtime.ReadOrigin.stale
              OwnerInput.Runtime.ReadOrigin.controls)
            if(LAST_READER AND EXPORT_FRAMES)
              # Reuse the startup rules, omitting only the declarations
              # specialized to the earlier recorded pair of examples.
              list(FIND THEOREM OwnerInput.Runtime.Initializer.separate first_entry_rule)
              list(SUBLIST THEOREM ${first_entry_rule} -1 entry_rules)
              list(REMOVE_ITEM entry_rules
                OwnerInput.Runtime.Initializer.bothEntries OwnerInput.Runtime.Initializer.restored
                Cells.StackBoundary.placed Cells.StackBoundary.both Cells.StackBoundary.begins
                Cells.Mounted.entries OwnerInput.Runtime.Unified.entries
                OwnerInput.Runtime.Concrete.narrow OwnerInput.Runtime.Concrete.wide
                OwnerInput.Runtime.ReadOrigin.bothWidths OwnerInput.Runtime.ReadOrigin.actualEntries)
            endif()
            if(PRIVATE_COPY OR SAVED_ELEMENT OR LAST_USE OR BINDINGS)
              # Neither form supplies the direct parameterized caller.
              # Each form below proves its own bindings and accesses.
              set(module "recorded_copy")
              if(RECORD_ENTRY MATCHES "/relay[.]tower$")
                set(module "recorded_relay")
              elseif(RECORD_ENTRY MATCHES "/restock[.]tower$")
                set(module "recorded_restock")
              endif()
              list(REMOVE_ITEM THEOREM
                OwnerInput.Runtime.forBoth OwnerInput.Runtime.readsBoth
                OwnerInput.Runtime.Effects.checkedBoth OwnerInput.Runtime.Returned.both
                OwnerInput.Runtime.Returned.fromBoth OwnerInput.Runtime.StableOwner.bothWidths
                OwnerInput.Runtime.Sequence.bothWidths OwnerInput.Runtime.CallerLoans.scopedAtBothWidths
                OwnerInput.Runtime.Acquire.both OwnerInput.Runtime.SliceCalls.both
                OwnerInput.Runtime.ReturnedLoan.targets)
              if(SAVED_ELEMENT OR LAST_USE OR BINDINGS)
                # Top-level owners have no exported caller. Element calls
                # have their own body and call-site proof below.
                list(FIND THEOREM OwnerInput.Runtime.Lent.index first_helper)
                list(SUBLIST THEOREM 0 ${first_helper} THEOREM)
                if(LAST_USE OR BINDINGS)
                  list(APPEND THEOREM
                    OwnerInput.Runtime.Many.split OwnerInput.Runtime.Many.pairs
                    OwnerInput.Runtime.Many.cons OwnerInput.Runtime.Many.grants
                    OwnerInput.Runtime.Many.combine OwnerInput.Runtime.Many.accesses
                    OwnerInput.Runtime.Many.closeAll OwnerInput.Runtime.Many.decideAt
                    OwnerInput.Runtime.Many.member OwnerInput.Runtime.Many.unchanged
                    OwnerInput.Runtime.Many.controls OwnerInput.Runtime.LastUse.reads
                    OwnerInput.Runtime.LastUse.writes OwnerInput.Runtime.LastUse.grant
                    OwnerInput.Runtime.LastUse.consume OwnerInput.Runtime.LastUse.commute
                    OwnerInput.Runtime.LastUse.continuation OwnerInput.Runtime.LastUse.exactCheck
                    OwnerInput.Runtime.LastUse.different OwnerInput.Runtime.LastUse.readValues
                    OwnerInput.Runtime.LastUse.memory OwnerInput.Runtime.LastUse.sound
                    OwnerInput.Runtime.LastUse.controls)
                  if(UPDATE_PRICES OR WRITE_THROUGH OR RETURN_PRICE OR RESTORE_PRICE OR GUARDED_RESTORE OR BRANCH_PRICE)
                    set(caller_scope_theorems
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.localEffect
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scopedEffects
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.grantedInside
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.beforeScope
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.leaveScope
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.keptAccess
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameAccess
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameGrants
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameStore
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.afterCallerStep
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.grantPart
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closeEvent
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.keptClose
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameClose
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closedFrame
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closedView
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.acceptClose
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.cleanupValidBoth
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.cleanupPermissions
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.pastClose
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.runCleanup
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.completeSegment
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.cleanupCaller
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.rightObject
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.otherLoans
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.selectiveReturn
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.finishSelected
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.finishExactly
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.zeroRemains
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.inferEnds
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.autoExactly
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.automaticReturns
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.returnControls
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.retireBoth
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.skipClaim
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.noPendingRead
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.lastUseCheck
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.inferredReads
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.pendingBytes
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.earlierLoan
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.readProtection
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.releaseProtection
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.savedBeforeCall
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.readLayout
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.savedValue
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.accessAtCall
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.arrivedBefore
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.incomingReads
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checkAtUse
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.untouchedJoin
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callUntouched
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.stillSaved
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.keepEarlier
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.untilSavedRead
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.actionCount
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callAndUse
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.savedMember
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.protectedUses
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.remainsMember
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.returnCompatible
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.lendLive
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.dropLive
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.accessLive
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.eventLive
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.schedulePreserves
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scheduleProgress
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.vectorFollows
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.vectorSchedule
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.reachableLoans
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.finishLoans
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.mapGrants
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.removeGrant
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.advanceGrant
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.grantOrigins
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.consumedActions
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.grantSources
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checkedSchedule
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.permissionRanges
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.pathSchedule
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.readerSchedule
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callerReads
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.finalReadControls
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.cleanupControls
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.rowsOfUses
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checksOfUses
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callerPermissions
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callerScalars
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.runCaller
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.unchangedCaller
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.unchangedNull
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callerIntact
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.resumeScope
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.bytesIn
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.enterScope)
                    set(plain_prices OFF)
                    if(BRANCH_PRICE AND (CHECKOUT_PRICE OR SHARED_PRICE OR CAPPED_PRICE OR TRIAL_PRICE OR LAST_READER))
                      set(plain_prices ON)
                    endif()
                    if(GUARDED_RESTORE OR GUARDED_OFFER OR GUARDED_SEQUENCE OR GUARDED_CHANGES)
                      list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.importedGuard)
                    endif()
                    if(GUARDED_RESTORE OR GUARDED_OFFER OR GUARDED_SEQUENCE OR GUARDED_CHANGES OR plain_prices)
                      list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.parsed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.run
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.safety
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.exactRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.continueAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.joinSteps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.stepsRun)
                    endif()
                    if(NOT BRANCH_PRICE)
                      set(word_family_theorems
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.initialSlots
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.initialWordsUnique
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.uniqueInitializers
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.refillWrites
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.repriceRows
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameArguments
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.atSameSlot
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.encodedPrices
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.wordBounds
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.fixedWords
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.admits32
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.admits64
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.recordedWords
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.runsInCaller
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scopedFamily
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.allWords
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.priceOfStep
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.priceOfRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.priceOfOutput
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.samePrinted
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.widerPrices
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.joinElements
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.labelStep
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.labelRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.fromElements
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.sourceStep
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.sourceRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.sourceIndices
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.beginCalls
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.closedAfter
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.atBoundary
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.extend
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.allInputs
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.callsRemain
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.repeatable
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.admissionSafety
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.bothAdmitted
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.elementValues
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.everyCallerOutput
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.printedAsExpected
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.outputOrigins
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.bothOutputs)
                    endif()
                    if(BRANCH_PRICE)
                      if(GUARDED_OFFER OR GUARDED_SEQUENCE OR GUARDED_CHANGES OR plain_prices)
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.upToTest
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.beforeTestRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.lowerAppend
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.sequenceRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.checked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.runGuarded
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.anyPrices)
                      endif()
                      if(GUARDED_CHANGES OR plain_prices)
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.routeSteps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.checkJoin
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.routeChecks
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.groupRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.advanceJoin
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.advanceRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.sameDecisions
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.checkedGroups)
                        if(GUARDED_CHANGES)
                          list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.guarded32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.guarded64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.ObservedChain.Stamped.trackingStarts)
                        endif()
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.groupsSafe
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.groupTrace
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.admittedGroups
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.allGroups)
                        if(GUARDED_CHANGES)
                          list(APPEND THEOREM
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.recordedGroups)
                        endif()
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.refillWrites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.repriceRows
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.atSameSlot
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.beginCalls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.closedAfter
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.atBoundary
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Series.extend
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.prefixRows
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.pricedRows
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.pricedFrame
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.groupBounds
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.recheckGroups
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.uniqueRaw
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.fixedGroups
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.nextCalls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.repeatGroups
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.repeatedBoth)
                        if(GUARDED_CHANGES)
                          list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.heapOfExecution
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.fillHeap
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.releaseShape
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.finalHeap
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.exercise
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.scalarIrrelevant
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.witness32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.witness64)
                        endif()
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.item
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.inRange
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.ordered
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.safe
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.fits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.separate
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.unchanged
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.keepsRead
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.place
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.resolve
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.store
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.ofGroups
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.bothFrames
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.empty
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.write
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.copy
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.resolved
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.unique
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.satisfied
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.install
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.moveOK
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.pointerOnly
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.scalarOnly
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.safe
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.Safe.slot
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.Safe.move
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.Safe.relay
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.Safe.load
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.Safe.store
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.Safe.capture
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.found
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.identifies
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.Safe.index
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.start
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.wordSlot
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.transfer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.capacity
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.fetch
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.verifiedBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.imageOf
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.verifiedSound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.checkedBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.elementFits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.install
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.takeAddress
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.moved
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.seed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.fill
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.listed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.saved
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.entry
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.sameWrites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.sameSlots
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.sameKinds
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.sameUse
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Entry.matches
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.proveSave
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.sameFillSites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.allSaves
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.missWrite
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.missMove
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.missFilled
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.missSave
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.ProvedSave.read
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.flagSize
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.flagWrite
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.onFlagWrite
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.loadIndex
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.offer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.advanceOffer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.reaches
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.reachAll
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.physicalEnd
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.partEnd
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.groupEnd
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.frameEnd
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.frameOwner
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.releaseTail
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.ReleaseTail.suffix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.mustOwn
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.cannotRepeat
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.ownerCopy
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.closeOwner
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readyAfterFill
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readyAfterBody
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.releaseOnPath
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.rootFits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.rootImage
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.keepsOwner
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.afterWrites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.sameTargets
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerKinds.repriceTargets
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.position
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.away
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.permits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.beforeLast
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.beforeRelease
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.excludesEnds
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.outsideWrites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.preservesEnds
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.fromPrefix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.checkedSites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.closesFromSites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.coversReprice
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.storeCons
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.fillStores
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.inPrefix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.earlierSlot
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.insideStores
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.fillEarlier
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.fillDemands
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.admittedFill
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.repriceTypes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.headerPositions
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.headerTags
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.headerEarlier
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.initialEarlier
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.checkedBranch
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.headerValues
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.headerStep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.headerAndFill
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.releases
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.everyRelease
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.allocatorMove
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.allocatorPosition
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.allocationTags
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.nullHeader
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.NullHeader.run
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.pointerSize
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.nullOutside
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.successfulEntry
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.checkedEntry
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.allocationCases
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.allocationFromCheck
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.advance
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.start
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.afterFill
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.admittedRemainder
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.move
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.moveRemainder
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.address
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.addressRemainder
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.listedRemainder
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.load
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.loadRemainder
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.savedRemainder
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.savedPrefix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.savedPrefixPrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.badListedLinks
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.badSavedLinks
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.missingReadByte
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.stopsAtCall
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.acrossCall
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.advanceTransfer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.transferSlots
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.noTarget
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.invoke
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.transfer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.earlier
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.outsideTransfer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.transferLocals.preserved
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.replayWriteAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.replayOwnerMove
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.transferReplay
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.copyRows
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.fromSave
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.fromSavePrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readThenTransferSound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.inferredTransferSound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.followTransfer)
                        if(GUARDED_CHANGES)
                          list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.followsBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.testAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.firstCompared
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.compare
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readAfterCopy
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.compareRemainder
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.KeepsSlot.thenKeep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.listedKeeps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.relayRemainder
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.inspectRemainder
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.updateRemainder
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.afterUpdate
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.skipUpdate
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.relayPointer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.atRefs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.fromDecision
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.loadPrint
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.displayChecked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.displayRemainder
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.throughComparison
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.inspectFirst
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.inspectBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.savedIndices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.checkedInspection
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.updateFirst
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.updatesBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.predicted
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.armWords
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.pathWords
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.throughArm
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.inspectChoice
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.saveResult
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.copyResult
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.samePrefix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.sameArm
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.traceAtJoin
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.joinChoice
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.armIsExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.prefixIsExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.joinFirst
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.joinedBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.displayIsExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.displayWords
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.displayTaken
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.displayAccess
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Inspection.displayJoined
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.displayFirst
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.displayBoth)
                        endif()
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.projectedWrites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.BodyRow.shorter
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.BodyRow.unambiguous
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.BodyRow.scan
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.nextRow_exists
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.progress
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.step
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowStep.order
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowStep.typed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowStep.physical
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.initial
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.pastSplit
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.pastMember
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.ownerBefore
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.ownerInPast
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.splitNames
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.futureDisjoint
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.pastLookup
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.futureRegions
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.KeepsSlot.imageWidth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.PastKept.imageOf
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.PastKept.matches
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.keepPast
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.futureWrites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.futureAtOwner
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.futureWrites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowCursor.current
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.whole
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowWalk.exhaust
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowRemainder.throughRows
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.projectedRows
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.withReleaseRows
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.rowWalksBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowInterval.append
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowInterval.skip
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowInterval.pastMarker
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.BodyRow.forward
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.BodyRow.writesAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowPath.coverage
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowInterval.reaches
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowPath.reaches
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowWalk.parsed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowInterval.remaining
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.ThroughRows.preservePath
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.ThroughRows.afterPath
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.declaredIn_mem
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.allDeclared_mem
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.scanUseOrder_step
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.useHeader
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.sourceSplit
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowCursor.useEvidence
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowStart.orderedUse
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.orderedUsesBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.orderedUseControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.BodyRow.sameControl
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.initializedStep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.slotMapJoin
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.writtenSource
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.BodyRow.written
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowPath.live
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowPath.initialized
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.checkedSourcesBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.skippedInitialization
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.oneEffect
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readyStack
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readyStackBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.putSame
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.equalStore
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.matchingReads
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.matchingReadsBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.scanLiterals
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.unalteredCount
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.literalChecks
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.anyPrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.anyPricesBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowInterval.lengthBound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.shorterControl
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readArgumentsAgree
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.sameArguments
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RowPath.append
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.storeTogether
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.runFrom
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.independent
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.runWithPrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.runWithPricesBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.started
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.entryEqual
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.noInitialBytes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.freshResultBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readPrice_safe
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.writePrice_safe
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.writePrice_readback
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.emptyPrice_valid
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.writePrice_valid
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.priceHeap_fits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readPrice_fits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readPrice_valid
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readAnswer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.writeAnswer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.checkedStep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.runStackPath
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.runStackExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.RunPath.writes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.liveBalance
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.CheckedHistory.balance
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.checkedHistory
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.releaseOnce
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.measuredSafely
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.afterRelease
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.suppliedAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.PrefixRun.balance
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.prefixFrom
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.observeWhen
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.everyBody
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.everyBodyBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.validateBody_sound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.initialWords
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.executeChecked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.validateBody_both
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.executeBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.replaceChecked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.packAppend
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.splitStream
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.headStream
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.routePair
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.guardRoute
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.compareRoute
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.site
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.decode
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Line.clear
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.skipArm
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.noDelimiter
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.guardMiss
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.compareMiss
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.compareHit
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.transport
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.execute)
                        if(GUARDED_CHANGES)
                          list(APPEND THEOREM
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.exact)
                        endif()
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.both
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.executeBothFrames
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.findLocal
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.bindings
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Bindings.lookup
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Bindings.name
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Bindings.required
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Bindings.lexical
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Bindings.reached
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.bindingsBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.cellFits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ValueIn.fits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ValueIn.store
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.stored
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.obtainArguments
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.transfers
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.destinationValue
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.writeValues
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.entryValues
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Terminal.step
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Terminal.skip
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Running.arguments
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.fromAppend
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Reached.invariant
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.flagValue
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.branchChoice
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.readFailure
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.writeFailure
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.allowed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Present.named
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.slotOf
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.canStore
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Reached.progress
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.finalRelease
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.finalReason
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.preserve
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.terminalBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.preserveBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CheckedExecution.finish
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.confirmed)
                        if(GUARDED_CHANGES)
                          list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.confirmedOutput
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.completeBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Relative.read
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.writeAtOffset
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Relative.write
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ValidEntry.rebase
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Relative.hasCell
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PairValue.typed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PairValue.valid
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Twin.equal
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Twin.address
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Twin.base
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PairValue.put
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WritePairs.keep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.readPairs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Relative.load
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Relative.save
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Relative.step
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.SlotRelation.store
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.SlotRelation.start
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.runElsewhere
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.relocate
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.anyBase
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.finishes32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.finishes64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.edgePrograms
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.wrongBase)
                        endif()
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.fillWords
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.fillValid
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.fillIds
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.ids
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.words
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.onlyLast_writesFor
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.lifetime
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.accepts
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.checked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.initialBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.checkedPrices32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.checkedPrices64)
                        if(GUARDED_CHANGES)
                          list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.priceRange
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.rangeControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.changedPrograms)
                        else()
                          list(APPEND THEOREM
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Finishes.printed)
                        endif()
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ValidEntry.cellAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriceAccess.enabled
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Initialized.load
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Initialized.save
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Bindings.keepsOwner
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Accurate.put
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Accurate.read
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Accurate.header)
                        if(GUARDED_CHANGES)
                          list(APPEND THEOREM
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.checkedCells)
                        endif()
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.wordBound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Detail.follows
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Detail.base
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.inspect_ok
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Accurate.next
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.safeRows.inspect
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.safeRows.noStop
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.allCells
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.inspect_literal
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.safeRows.putLiteral
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.safeRows.address
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.safeRows_writesFor
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.cells
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.finishes)
                      endif()
                      if(plain_prices)
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.plainCells
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Finishes.history
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.completes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.complete32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.complete64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.plainOutput
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.plainHistory
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.incomplete
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.plainControls)
                        set(physical OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Physical)
                        foreach(name IN ITEMS ordered slots header installed instructionRun sound)
                          list(APPEND THEOREM ${physical}.${name})
                        endforeach()
                        foreach(name IN ITEMS inspect live revoked retained stillRevoked noLaterUse
                            backedAtStart takeBack_kept backedNext separate issuedNext writer hasLoan
                            exclusive permits follow sound layoutSame sameGrants unchanged allPrices
                            originals protected32 protected64)
                          list(APPEND THEOREM ${physical}.Loans.${name})
                        endforeach()
                        if(CHECKOUT_PRICE)
                          foreach(name IN ITEMS conflict renew releaseSource)
                            list(APPEND THEOREM ${physical}.Loans.${name})
                          endforeach()
                        endif()
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.logState
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.erase
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.sameLog
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.link
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.single
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.family
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.family32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.family64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.samples
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.agree
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.matched
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.apart
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.loadKeeps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.storeKeeps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.operation
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.advanceKeeps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.runKeeps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.supplied
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.supplies32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.supplies64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.locate
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.earlier
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.eachRead
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.source32ForEveryInput
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.source64ForEveryInput
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.Writer.found
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.Writer.unique
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.exactReads
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.unique32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.unique64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.firstDigits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.readAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.loadDigits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.storeDigits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.opDigits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.stepDigits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.everyLoad
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.provenPath
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.bytes32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.bytes64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.sameProducer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.preceding
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.joinMap
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.sameSource
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.captured
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.parts
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.together
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.original
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Admitted.stride
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.WithCaller.Admitted.stride
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.WithCaller.empty
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.WithCaller.cleared
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.WithCaller.alignedCell
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.WithCaller.fit
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.WithCaller.unchanged
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.WithCaller.read
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.WithCaller.write
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.WithCaller.operationMaps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.WithCaller.advanceMaps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.WithCaller.simulate
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.fromEmpty
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.countSegment
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.countScalars
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.realize
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.fromExecution
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.noEarlyRelease
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.emptyPrefix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.actual32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.actual64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.recordedEntry
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.checkout
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.outside
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.complete
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.written
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.close
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.compatible
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.grant
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.cut
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.starts
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.remains
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.preserves
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.hold
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.pass
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.each
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.protects
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.authorize
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.checkout
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.conflict
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.outstanding
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Interval.controls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.retained
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.one
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.avoiding
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.returning
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.pairwise
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.after
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.remainingTracked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.allGrants
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.shares
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.addFirst
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.lending
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.dismiss
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.passes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.accepted
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.nowFull
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.heldElsewhere
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.newElsewhere
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.keepsCount
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.whole
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.allAtRead
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.dropPrefix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.issue
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.reaches
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.occurrences
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.simultaneous
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.protects
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.authorize
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.checkout
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Together.pairControl
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Slots.physical
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Slots.one
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Slots.underlying
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Slots.stepsMatch
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Slots.fromRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Slots.bindSlots
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Slots.inPlace
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Slots.reflected
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Slots.checkout
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.store
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.initialSlots
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.ptrAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.scalarIsNotPtr
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.assign
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.rooted
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.declaredPointer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.usedSource
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.initial
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.traces
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.reflected
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Origin.checkout)
                        if(CHECKOUT_PRICE)
                          list(APPEND THEOREM
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.starts
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.parsed
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.head
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.follows
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.past
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.defined
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.unique
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.pricePair
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.bothPrices
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.skipsReceipt
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.nameAll
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.attach
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.checkout
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Routes.receiptRead
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.References.oneReader
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.References.twoReaders
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.References.livePair
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.References.sameMachine
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.References.point
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.References.identify
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.References.attach
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.References.checkout
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Lifespan.reachesLater
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Lifespan.continues
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Lifespan.drops
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Lifespan.through
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Lifespan.across
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Lifespan.regroup
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Lifespan.everyRead
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Lifespan.attach
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Lifespan.checkout
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Duration.without
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Duration.invariant
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Duration.actionsKept
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Duration.second
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Duration.remaining
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Duration.atIndex
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Duration.assign
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Duration.allAssigned
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Duration.attach
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Duration.checkout
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.step
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.visit
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.both
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.readerAt
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.begins
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.producer
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.base
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.byteAddress
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.injective
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.control
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.select
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.label
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.attach
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Aliases.checkout
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Discover.shapes
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Discover.agree
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Discover.unique
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Discover.selected
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Discover.identify
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Discover.attach
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Discover.checkout
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Renewal.step
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Renewal.visit
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Renewal.both
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Renewal.control
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Renewal.onlyWriter
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Renewal.factors
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Renewal.storeCases
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Renewal.issue
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Renewal.verify
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Renewal.attach
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Renewal.checkout
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.head
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.visit
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.across
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.earlier
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.both
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.controls
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.extend
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.avoid
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.beforeLiteral
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.started
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.origin
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.resolve
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.attach
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Fresh.checkout
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Twins.rerouted
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.ByteRun.Twins.sameValue
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.changed
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.directions
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.suppliesCases
                            OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.AccessLog.stale)
                        endif()
                        foreach(name IN ITEMS preserved skipped sound entry origins backing complete
                            verified anyPrices all32 all64 rejectsNull witness witness32 witness64)
                          list(APPEND THEOREM ${physical}.Allocation.${name})
                        endforeach()
                        foreach(name IN ITEMS preserves finish sound compatibleRows ended
                            observedRows)
                          list(APPEND THEOREM ${physical}.WholeHeap.${name})
                        endforeach()
                        foreach(name IN ITEMS splitWrites declared suffix current ordered aligned
                            apart affect writing)
                          list(APPEND THEOREM ${physical}.WholeHeap.Synchronized.${name})
                        endforeach()
                        foreach(name IN ITEMS short increasing dense atRead checked closed offered
                            collect countsExist assign inside releaseAll lend visit full ticketed
                            classify opened extend surrounding arrives
                            currentGrant issuedHere contiguous thisRead exactUse verified sound
                            prices all32 all64)
                          list(APPEND THEOREM ${physical}.WholeHeap.LiveReaders.${name})
                        endforeach()
                        foreach(name IN ITEMS clearedAt entries pendingValid oldBytes clearsPadding bad
                            exercise bothLayouts)
                          list(APPEND THEOREM ${physical}.WholeHeap.Reuse.${name})
                        endforeach()
                      endif()
                      if(GUARDED_CHANGES)
                        set(module "recorded_guarded_changes")
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.finishesPrices32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.finishesPrices64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.rejectsUnsafe
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.armControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.copyArm.exact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.AtRows.lines
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.AtRows.stream
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.AtRows.cursor
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.checkedCall
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.transferTargets
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.decisionsTotal
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.guardAgreement
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.guards
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.withGuards
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.flagReadBack
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.FromGuard.routes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.GuardAgreement.steps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.guardedRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.guardInputsBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.guardedPrices32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.guardedPrices64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.guardControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Reached.remaining
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Finishes.remaining
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.copyTemporaries
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.writtenWord
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ContainsWord.keep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ContainsWord.pair
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Remaining.advance
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Remaining.move
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Remaining.address
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Remaining.index
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Remaining.writePair
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.otherCells
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Remaining.transfer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.GuardedRun.results
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.copiedPrices32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.copiedPrices64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Placed.size
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Placed.length
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Placed.entry
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Placed.initial
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Placed.inside
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Represents.permit
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Represents.stored
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Represents.checkedStep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.releaseRow
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.continueState
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Placed.actions
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.scalarOutside
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.BodyActions.segment
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Placed.otherObjects
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.BodyActions.close
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Finishes.allocated
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.allocateTransfers
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.allocatedPrices32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.allocatedPrices64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.recycledControl
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.recycledBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.selectedGuard
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.checkObject_sound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.blockLarger
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.listLarger
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.oldOrNew
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.fillHead
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.splitFree
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.validPlacement
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.firstSpace_eq
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.firstSpace_aligned
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.maxRoom
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.paddedFits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CheckedObject.places
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CheckedObject.inBudget
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CheckedObject.allocates
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Finishes.printed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Finishes.enters
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CheckedObject.runs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.objectSafety
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.checkObjectBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.InitialPrices.object
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.object32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.object64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.atLimit
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.edgeSpace
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.reusedSpace
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CheckedObject.onSuccess
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.edgeOutput
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.FreeLayout.cons
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.FreeLayout.tail
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.FreeLayout.place
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.FreeLayout.mark
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.FreeLayout.merge
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.stepPadded
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.maxAligned
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.maxBounded
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.HeapSpace.reserve
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.HeapSpace.release
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.BodyActions.finalState
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CheckedObject.returns
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.OneCall.thenCall
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ProgramList.runs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CallsMade.length
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.releaseUses
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.OwnExecution.heap
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.OwnExecution.retired
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.twoUses
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.reuseBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.noRoomKeeps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.noRoomBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.checkCalls_sound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.callsWith_length
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.OneCall.prefixes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.checkCalls_history
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Placed.noPriorWrites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CurrentBytes.next
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CurrentBytes.read
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.BodyActions.sourced
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.OwnExecution.sources
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CallsMade.everyCall
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.sourceSafety
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.sameTailStore
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LatestStore.covered
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.equalStores
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.FitsCalls.check
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.checkBothCalls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.sourced32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.sourced64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.invalidCall
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.invalidExamples
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.wrongWidth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.changedAccepted
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.sameValueBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.BodyActions.uniqueRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.BodyActions.computes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.OwnExecution.computes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CheckedObject.runnable
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CallsMade.computes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.CallsMade.uniqueRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.checkedExecution
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.everyComputedResult
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.everyDerivedRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.entryCases
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.runnableIff
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.computedNoRoom
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.computedTwice
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.computedReuse
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.lifetimeControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.entryControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.checkedBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.directPrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.slotAvailable
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.guardLayout
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.position
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.resolved
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Imported.inverse
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Imported.unique
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Imported.projected
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Imported.targets
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Imported.codeBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Imported.selected
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Imported.sameGuard
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.invalid
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.accepts
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.binding
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.runs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.safe
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.reject
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.startBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.startupChecked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.startupBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.startupMap
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.changePrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.editedBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.missingHelper
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.malformed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.differentProgram
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Startup.stackEdge
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Imported.sourceChange
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Imported.controls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.GuardFrame.matchSlot
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.GuardFrame.otherLocals
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.literalIn
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.unmodified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.kept.trans
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.filled
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.bindAll
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.readSupplied
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.reserveCaller
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.enterChecked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.liftMembers
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.keepPrefix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.sparseReady
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.sparsePlan
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveEntry.suppliedArgs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveExit.releaseAll
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveExit.writeResult
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveExit.resumeCaller
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveExit.separated
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveExit.returnTyped
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.readyAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.newSlot
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.readAgrees
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.compute
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.startVal
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.fill
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.localStep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.inspectedHere
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.testStep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.operand
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.typedInputs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.bounded
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.boundedSmall
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveBody.noOuter
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveDecision.first
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveDecision.push
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveDecision.choose
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveDecision.finish
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveDecision.group
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveDecision.runGuard
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveDecision.exactBit
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.seek
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.indexCut
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.used
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.beforeGuard
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.listed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.offset
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.atSlot
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.liveMark
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.member
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.initialized
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.restored
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.sameAnswer
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.guardSlot
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.toOwner
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveOwner.branches
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.targetIrrelevant
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.erase
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.frontAreas
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.ready
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.place
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.selected
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.entryRule
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.checked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.checkedLayouts
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.callerSites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.fromAllocation
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.bothPrograms
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.sameCalls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.change
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LiveCertificate.badSites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.restored
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.prefixAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.synchronized
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.checked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.ownerBase
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.preserves
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.every
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.owner
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.revoked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.binding
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.both
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.ReturnedOwner.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.selected
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.checked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.both
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.located
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.reachableUse
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.outOfUse
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.derives
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.atGuard
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.calls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.programs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.filled
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.change
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.alternatives
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.PriorLoan.indirect
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.fresh
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.stable
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.skip
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.input
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.produced
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.unused
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.liveMember
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.putEarlier
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.putHere
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.current
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.validAddress
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.headValue
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.used
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.throughout
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.programs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.LoanSlot.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.both
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.carry
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.append
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.history
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.origin
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.operand
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.atUse
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.programs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.filled
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.change
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Covered.missing
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.both
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.providerAppend
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.same
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.identified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.suffix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.permitted
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.exclusive
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.discipline
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.atWrite
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.programs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.filled
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.change
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteLoan.controls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.checked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.inspect
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.both
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.visited
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.distinct
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.noProvider
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.noneLater
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.includes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.programs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.original
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.initialUses
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.literalBans
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.filledBans
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.putLiteral
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.address
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.writes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.unchanged
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.change
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.originalShape
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.marked
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.conflict
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.DirectLoan.skipped
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteBytes.shorter
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteBytes.shrink
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteBytes.samePrefix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteBytes.separate
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteBytes.ranges
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteBytes.atWrite
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteBytes.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriteBytes.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Lender.stable
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Lender.skip
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Lender.movement
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Lender.empty
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Lender.reached
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Lender.extend
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Lender.source
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Lender.atWrite
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Lender.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.Lender.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.TypedLoan.cursor
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.TypedLoan.need
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.TypedLoan.tag
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.TypedLoan.cell
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.TypedLoan.slots
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.TypedLoan.atWrite
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.TypedLoan.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.TypedLoan.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.StoreVersion.transition
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.StoreVersion.laterUses
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.StoreVersion.effect
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.StoreVersion.atWrite
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.StoreVersion.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.StoreVersion.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.captured
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.keep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.openedAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.copiedAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.current
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.prepend
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.afterRow
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.cross
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.through
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.exampleCheck
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.snoc
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.recent
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.unchanged
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.skip
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.canWrite
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.carried
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.created
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.copied
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.unused
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.preserve
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.simulate
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.every
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.programs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.filled
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.change
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.UntilUse.controls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.VersionWidth.cost
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.VersionWidth.room
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.VersionWidth.small
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.VersionWidth.words
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.VersionWidth.beforeAndAfter
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.VersionWidth.sameSize
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.VersionWidth.lengths
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.VersionWidth.atUse
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.VersionWidth.certified
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.VersionWidth.revised
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.otherProgram
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.wrongProgram
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.invalidTag
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.alteredRejected
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.tagged
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.tag
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.slots
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.lookup
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.stepExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.armExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.nonzero
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.combineExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.sameCurrent
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.sameTail
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.toTable
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.bothPaths
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.controls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.BranchWords.overflow
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.save
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.savedBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.restoreWord
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.restoredBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.rejectsChanges
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.twoArmPaths
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.guardPathBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.routeControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.original32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.original64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.thresholdRuns
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.priceFailures
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.originalStacks
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.boundaryStacks
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.checkedOriginal
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.checkedThresholds
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.extraRelease
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriterExample.casesBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriterExample.equalResult
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriterExample.found
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriterExample.visited_sound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriterExample.visits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Initializer.WriterExample.bothReached
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.changedProjections
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.valueWidth32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.valueWidth64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.allPricesBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.firstOfferBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.flagControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.missingInput
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.price
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.discountSafe
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.discount
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.onSale
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.atSale
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.offerChoice
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.offerChoiceBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.otherSlot
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.discountKeeps
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.discountSitesBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.repriceDiscount
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.discountRejects
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.comparisonSuffix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.bothPaths
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.firstDecisionBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.nextChoice
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.lastChoice
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.guardedChoices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.guardedDisplay
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.printedPrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.exactChain
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.outputBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.guardedOutput
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.guardedOutputBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.projectedPrintControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.stalePrint
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.atPrint
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.samePrint
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.printPriceBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.beyondArray
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.zeroOnly
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.skipGuard
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.continueAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.skipBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.repriceSkip
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.skipBothPrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.skipControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.spareWord
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.checkedSpare
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.movePrice
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.restoreCheck
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.untilRestore
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.restorePoint
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.againAtPrice
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.restorePointBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.restoreChosen
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.atSecond
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.restoreRowsBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.repriceRestore
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.restoreRowsPrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.branchBytes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.secondPrint
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.secondPrintBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.repriceSecondPrint
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.secondPrintPrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.secondDisplayControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.secondDisplayIdentity
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.seenTwice
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.atSecondDisplay
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.showSecond
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.twoDisplaysBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.placedWrites
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.rowControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.admittedSuffixBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.wrongReleaseSource
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.elementReleaseDenied
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.repriceSuffix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.repriceSuffixBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.exchangedRelease
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.exchangeControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.rootControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.siteAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.testEnds
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.endControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.headerValueControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.headerSiteControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.projectedEarlier
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.projectedHeader
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.nullControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.bothOutcomes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.bothOutcomesFor
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.savedPrefixBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.acrossCallBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.readThenTransferControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.inferredTransferControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.savedTransferBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.inspectionControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.updateControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.joinControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.physicalPrintControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.displayGroupControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.lastCopy
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.lastCopyBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.repriceLastCopy
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.lastCopyPrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.lastCopyControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.lastCopyOperands
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.indexPrint
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.finalPrint
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.finalPrintBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.repriceFinalPrint
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.finalPrintPrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.finalDisplayControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.finalDisplayIdentity
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.closeAtEnd
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.closeAtEndBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.repriceClose
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.closePrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.closeControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.closeOperands
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Across.thenDo
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Across.empty
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Across.single
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Across.endHere
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Across.read
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Across.save
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Across.copy
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Across.write
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.bodyOpsEq
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.salePath
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.restorePath
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.bodyRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.doneAtEnd
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.traceMatches
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.throughClose
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.conclude
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.safeThroughReleaseBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.restoreEarlier
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Safe.twoMoves
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Bound.restoreStores
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.parsedRestore
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.parsedRestoreBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.BodyClosed.finish
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.ThroughClose.fromHeader
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.ThroughClose.fromEntry
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.joinAllocation
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.fromResultBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.entryControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.wrongRoot
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.rejectStaleOwner)
                      elseif(GUARDED_OFFER OR GUARDED_SEQUENCE)
                        if(GUARDED_SEQUENCE)
                          set(module "recorded_guarded_sequence")
                        else()
                          set(module "recorded_guarded_offer")
                        endif()
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.guarded32
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.guarded64
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.recordedGuard
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.forEveryGuardedOffer)
                      elseif(OFFER_HELPER)
                        set(module "recorded_offer_helper")
                        list(APPEND THEOREM OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.importedGuard)
                      elseif(OPTIONAL_OFFER)
                        set(module "recorded_optional_offer")
                      elseif(LOCAL_OFFER)
                        set(module "recorded_local_offer")
                      elseif(CHOOSE_PRICE)
                        set(module "recorded_choose_price")
                      elseif(CAPPED_PRICE)
                        set(module "recorded_capped_price")
                      elseif(TRIAL_PRICE)
                        set(module "recorded_trial_price")
                      elseif(PRICE_CHANGES)
                        set(module "recorded_price_changes")
                      elseif(SHARED_PRICE)
                        set(module "recorded_shared_price")
                      elseif(CHECKOUT_PRICE)
                        set(module "recorded_checkout_price")
                      elseif(LAST_READER)
                        set(module "recorded_last_reader")
                      elseif(LOCAL_PRICE)
                        set(module "recorded_local_price")
                      elseif(BRANCH_CALL)
                        set(module "recorded_branch_call")
                      elseif(SALE_LABEL)
                        set(module "recorded_sale_label")
                      else()
                        set(module "recorded_branch_price")
                      endif()
                    elseif(RETURN_PRICE)
                      set(module "recorded_return_price")
                    elseif(GUARDED_RESTORE)
                      set(module "recorded_guarded_restore")
                      list(APPEND THEOREM
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.checkedLine
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.lineRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.verified32
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.guarded32
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.verified64
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.guarded64
                        ${word_family_theorems}
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.recordedGuard
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.scopedWords
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.prefixRows
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.pricedRows
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.pricedLine
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.priceBounds
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.fixedLine
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.scopedPrices
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.recoveredLine
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.admissionSafety
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.recheckLine
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.GuardCopy.bothLines
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.recordedPrices
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.allRestores
                        ${caller_scope_theorems})
                    elseif(RESTORE_PRICE)
                      set(module "recorded_restore_price")
                    elseif(WRITE_THROUGH)
                      set(module "recorded_write_through")
                    else()
                      set(module "recorded_update_prices")
                    endif()
                    set(inputs --record-bindings "${RECORD_ENTRY}")
                    if(GUARDED_CHANGES)
                      list(APPEND inputs --guarded-example)
                    elseif(SHARED_PRICE)
                      list(APPEND inputs --shared-example)
                    elseif(CHECKOUT_PRICE)
                      list(APPEND inputs --checkout-example)
                    elseif(FORK_LOANS)
                      list(APPEND inputs --check-loans)
                    endif()
                    if(NOT BRANCH_PRICE AND NOT GUARDED_RESTORE)
                      list(APPEND THEOREM ${word_family_theorems} ${caller_scope_theorems})
                    endif()
                    list(APPEND THEOREM
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.executesCopy
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.executesWrite
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.newName
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.written
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.later
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.opened
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.advanced
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.renewed
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.renewing
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.exact
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.noNames
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.fromStart
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checkedStore
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checks
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checked
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.keepsWord
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.keepsCopy
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.retainOther
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.usedName
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.usedIndex
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.exclusive
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.argumentChecks
                      OwnerInput.Runtime.ElementCall.evaluate
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.available
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.afterOp
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.returns
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.afterReaders
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.afterSource
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.moreWordsJoin
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.moreChecked
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.extraCount
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.readSourcesExact
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.uniqueSources
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.decodeBody
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.uniqueBody
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.expandedVisits
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.expandedGrant
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.throughout
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.onLoans
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.link
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.recorded)
                    if(BRANCH_PRICE)
                      list(APPEND THEOREM
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.mergeEarlier
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.mergeCurrent
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.mergeExact
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.tickEarlier
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scannedEarlier
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.tickExact
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scannedExact
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.labelsSame
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.splitExact
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.forkExact
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.visitsAppend
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sharedWrites
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.bindingVisits
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.bindingWords
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.boundUntilRead
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.liveUntilRead
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.bodyWrites
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.wordWrites
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.cleanPrefix
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.observedRows
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.observedSource
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.earlierOps
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sharedInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.armReads
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.everyReader
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.agreedAt
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.agreeBind
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.agreeScan
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closeSplit
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scopedExact
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.overlapControls
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseSplit
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.usedLocals
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.readerControls
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.nameRemains
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sealedArm
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.slotAccess
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.finalMention
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.localLifetime
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sealFork
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closedDirect
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.directRequired
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.chosen
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.labelsAppend
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.unstamp
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.projectedLabels
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.projectedBind
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.extraJoin
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.interleave
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closeMixed
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.keepReader
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.allWrites
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.blockExact
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.acrossExact
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.mixedConflict
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scanReads
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closeRead
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.afterWord
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstTouch
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstRead
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstBound
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.shortLoan
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.actualTargets
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.afterVisits
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.enteredBefore
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.priorBinding
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.laterUse
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.fullScan
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.inspectedBody
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.unchangedBody
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.visitJoin
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.afterPut
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.demanded
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.writerOutside
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.liveStore
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.reachWrite
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.splitWords
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.instrJoin
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.storeInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.usedByCall
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callSlots
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callGrant
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.reachCall
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.splitCall
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.enterBlock
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameCell
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.keptUntil
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.accessSplit
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstEffect
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.earlierSource
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.earlierInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.updateOne
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.updatedWord
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.currentInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.copyWriter
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.copiesInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.indicesInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.savedStep
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.savedBeforeUse
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.reachPrint
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.printsInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.endsAliases
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.indexedWritesInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.indexedCopiesInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.waitingInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.localCallControls
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.throughRelease
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.protectedNames
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.forkProtection
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checkReachable
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checkConditionalCall
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.beforeTest
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.wordsAppend
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.readsCondition
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.takenPath
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.emptyTable
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.tableWrite
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.tableLocal
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.tableIndex
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.tagWithin
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.readTag
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.joinedTag
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.tableArm
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.keepSlot
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.joinedEarlier
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.writerOld
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.joinedName
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.joinedCurrent
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.joinedExact
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.tableSplitExact
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.unchangedDirect
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.tableExact
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.certifiedTable
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.noEscape
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.savedConflict
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scopedControls
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.storeControls
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.eitherPath
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.slotsInArms
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.insideEither
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.apartAppend
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.oneRow
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.rowSlots
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.preservesCopies
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.liveCopies
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.forkCopies
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.visitSource
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.exclusiveWrites
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closedReads
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.armSlots
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.forkSlots
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closedFork
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scopeArm
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.splitScopeWords
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.skipsJoin
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.hiddenWord
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameInstruction
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameOutcome
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.declaredWord
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameOptional
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.privateFork
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.afterLoad
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.extendEnd
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.finalLoad
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.lastBytes
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.endDefined
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.physicalBytes
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.forkBytes
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.usedBytes
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.initialBytes
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.forkRead
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.directOperands
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.noHiddenArm
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.absentRows
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.skipFork
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closedForkCopies
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.initialSlots
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.initialWordsUnique
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.uniqueInitializers
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameForkSlots
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.branchInitializers
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.fixedFork
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checkedFork
                        ${caller_scope_theorems}
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scopedPath
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callerFork
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.everyForkInitialization
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.linkFork
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.beforeBinding
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.loadVisit
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.liveSource
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.interveningAlias
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sourceInstruction
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scalarOfLoad
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sourceOfWrite
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.writeInput
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.latestSupply
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.backedByRead
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.prefixOfUpdates
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.splitAtBinding
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.bindingBytes
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.supplyControls
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.loadInRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.cutAcross
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.noSuffix
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.unchangedRows
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.prefixRows
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.suffixRows
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.oneSegment
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.surroundingRows
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.nextSegment
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.coveredBranch
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.coveredFork
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.actualLoadEvents
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.preparedLoads
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.pathSources
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.allForkLoads
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.forkEvents
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.recordedEvents
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.observedBytes
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.exactLoad
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.uniqueLoad
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.splitPhysical
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.leadingLoad
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.allLoads
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.loadControls
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.decisionLoads
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.projectedLoads
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.stripRows
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.conditionOperands
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.directSource
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.conditionKind
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.testOperands
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameMarker
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.testBoundary
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.uniqueForkTest
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.projectedTest
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.recordedLoads
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.readsAdvanced
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.priceOfStep
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.priceOfRun
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.priceOfOutput
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.samePrinted
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.pricePrefix
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.priceOfTest
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.priceCompared
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.computeFork
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.replayFork
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.totalFork
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.widerPrices
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.wordLT
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameSelected
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameForkOutput
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.forkOnBoth
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.allForkInputs
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.inputResults
                        OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.bothInputs)
                      if(PRICE_CHANGES OR GUARDED_CHANGES OR plain_prices)
                        list(APPEND THEOREM
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.keepEntry
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.tableReader
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.directSummary
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.storesRepresent
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.armRepresents
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.writerRepresents
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.atJoinExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.keptTable
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.initialCounts
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countCurrent
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countBinding
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countIndexed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countNamed
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countScan
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countedArm
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countedStores
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.directRows
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.absentDecisions
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.skipChain
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countJoinExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.accessBudget
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.extraVisits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.visitBudget
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.bumpBound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countStepBound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.counterRoom
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.armRoom
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countPairSafe
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countedWriters
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.countControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Population.same
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Population.emptyAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Population.useOne
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.noFirstUses
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseBind
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseFinish
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseNone
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseStart
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseRemaining
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseRead
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseStore
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseRenew
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.forwardFirst
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.blockedFirst
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseStepBound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseRoom
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.settledBranch
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.firstUseControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.agreeParts
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.agreeVisits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.agreeHidden
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.laterVisits
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.laterBind
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.accessesAgree
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.refersAgree
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.laterRefs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.agreeRoute
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.chosenNext
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.samePermissions
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.localsInRun
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.allReaders
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.armsOfChain
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scopedChoices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.advancedValid
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.visitAssoc
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.stepPaths
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.walkExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.refJoin
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.wordJoin
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callsJoin
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scopeJoin
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.moreDefinitions
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.printCounters
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.slotsStep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.slotsAfter
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.slotPresent
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.betweenSlots
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.betweenScopes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.armBounds
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.routesInScope
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.choicesBetween
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.localCopies
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.throughScopes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.defsJoin
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.chainCopies
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.chainSafe
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.valuesReady
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.choicesExist
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.canChoose
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.routeObserved
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.passedJoin
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.onEachRoute
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.argumentRoutes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.startIndex
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.reverseIndex
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.noteOnce
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.clearRead
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.clearedRow
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.reuseRows
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.notedStep
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.loggingArm
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.armLogPair
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.loggedBound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.rememberBound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.scratchBound
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.untouchedStore
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.untouchedArm
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.clearLastAt
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.resetBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.resetControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.exchangeCounters
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.dormantAgreement
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.dormantScan
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.dormantExact
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.advanceLog
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.allJoins
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checkedJoins
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.encodedSlots
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.routeSlots
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closedChain
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameAdvance
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.hiddenFuture
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameDecisions
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.expiresAfterArm
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.privateChain
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.stillHidden
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.noFurtherUse
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.encodedBytes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.chainBytes
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.executedPrefix
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.chosenReads
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.routeReads
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.privateOperands
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.closedCopies
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameCallSlots
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.fixedBody
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checkedDecisions
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.callerDecisions
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.nestedControls
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.everyInitialization
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.linkChain
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.encodedChainLoads
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.coverDecisions
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.coveredChain
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.allDecisionLoads
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.chainEvents
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.checkedInputs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.chainLoads
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.projectedChainLoads
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameComparisons
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.uniqueChainTests
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.projectedTests
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.priceOfChoices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.pricesChosen
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.computePrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.replayPrices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.totalChain
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.samePriceChoices
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.sameChainOutput
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.chainOnBoth
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.allChainInputs
                          OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.severalChoices)
                        foreach(name IN ITEMS arm afterArm mergeBits bothArms advance across
                            readCurrent demanded splitAtJoin fromCheck atTest atLoads safe
                            controls linked projected)
                          list(APPEND THEOREM "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Repeated.${name}")
                        endforeach()
                        foreach(name IN ITEMS ForkEntry.insideAt ForkEntry.elementsFit ForkEntry.fromSite
                            ActualAccess.included ActualAccess.complete ObservedChain.size
                            ObservedChain.inherited ObservedChain.locate ObservedChain.linked ObservedChain.projected
                            ObservedChain.regroup ObservedChain.follow ObservedChain.observedAt
                            ObservedChain.acrossTables ObservedChain.projectedIntervals)
                          list(APPEND THEOREM "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.${name}")
                        endforeach()
                        foreach(name IN ITEMS atRow reflected single sameBit original found savedAt
                            through untouched justified initial confirm controls projectedPairs
                            Origins.determined Origins.unique Origins.controls Origins.reconstructed
                            Coverage.cover Coverage.certified Coverage.complete
                            SharedAfter.oneArm SharedAfter.onlyWriter SharedAfter.exclusive SharedAfter.complete
                            SharedAfter.bothKeep SharedAfter.separate SharedAfter.shared SharedAfter.bothLayouts
                            SharedAfter.namesFit SharedAfter.joinClear SharedAfter.absent SharedAfter.clearRoute
                            SharedAfter.splitRoute SharedAfter.noStore SharedAfter.preserve SharedAfter.onPath
                            SharedAfter.fromVerification SharedAfter.allInputs SharedAfter.allLayouts)
                          list(APPEND THEOREM "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.ObservedChain.Stamped.${name}")
                        endforeach()
                        if(SHARED_PRICE)
                          foreach(name IN ITEMS exampleAt actual witness)
                            list(APPEND THEOREM "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.ObservedChain.Stamped.SharedAfter.${name}")
                          endforeach()
                        endif()
                        foreach(name IN ITEMS PairRows.roundTrip PairRows.atCut PairRows.controls
                            OrderedCopy.scopeAt OrderedCopy.dropEarlier OrderedCopy.underPrefix
                            OrderedCopy.usedOn OrderedCopy.bothNeeded OrderedCopy.readArm
                            OrderedCopy.inOrder OrderedCopy.skipEarlier OrderedCopy.distinctWrite
                            OrderedCopy.fromCheck OrderedCopy.reachRead OrderedCopy.observeLater
                            OrderedCopy.dropBefore OrderedCopy.exactPosition OrderedCopy.copyAndPrint
                            OrderedCopy.printed OrderedCopy.display OrderedCopy.prefixControls)
                          list(APPEND THEOREM "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.${name}")
                        endforeach()
                        if(SHARED_PRICE OR CHECKOUT_PRICE)
                          list(APPEND THEOREM "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OrderedCopy.bothWidths")
                        endif()
                        foreach(name IN ITEMS
                            AutoCopy.atSite AutoCopy.sameResult WholeWord.joined
                            WholeWord.fillActions WholeWord.stepActions WholeWord.bodyActions
                            WholeWord.fresh WholeWord.afterRead WholeWord.afterWrite
                            WholeWord.withinBounds WholeWord.nextLive WholeWord.regroupActions
                            WholeWord.cut WholeWord.snoc WholeWord.different
                            WholeWord.atEnd WholeWord.extend WholeWord.findLast
                            WholeWord.allReads WholeWord.whole WholeWord.fromCheck
                            WholeWord.renumber WholeWord.entryMarked WholeWord.numberJoin
                            WholeWord.splitMarked WholeWord.seePrefix WholeWord.counted
                            WholeWord.exported WholeWord.automatic WholeWord.bothRecords
                            Inventory.app Inventory.counters Inventory.filled Inventory.one
                            Inventory.body Inventory.closeUnchanged Inventory.footprint
                            Inventory.selectedRun Inventory.family Inventory.events
                            Inventory.allocationPair Inventory.verified Inventory.bothRecords)
                          list(APPEND THEOREM "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.${name}")
                        endforeach()
                        if(CHECKOUT_PRICE)
                          list(APPEND THEOREM "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.Inventory.altered")
                        endif()
                      endif()
                    endif()
                  elseif(SWAP_PRICES)
                    set(module "recorded_swap_prices")
                    set(inputs --record-bindings "${RECORD_ENTRY}")
                    list(APPEND THEOREM
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.permitted
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.replaces
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.safe
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.absent
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.present
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.addWord
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.appendEmpty
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.oneStep
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.allSteps
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.recovered
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.runs
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.allocated
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.callerSwap
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.everySwap
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.connect
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.controls
                      OwnerInput.Runtime.BindingTime.SavedWord.Restore.recorded)
                  elseif(BINDINGS)
                    if(ELEMENT_CALL)
                      set(module "recorded_element_call")
                    elseif(COPY_REFERENCE)
                      set(module "recorded_copy_reference")
                    elseif(ELEMENT_STORE)
                      set(module "recorded_element_store")
                    elseif(PREVIOUS_PRICE)
                      set(module "recorded_previous_price")
                    elseif(SAVED_READ)
                      set(module "recorded_saved_read")
                    elseif(INDEX_READ)
                      set(module "recorded_index_read")
                    else()
                      set(module "recorded_bindings")
                    endif()
                    set(inputs --record-bindings "${RECORD_ENTRY}")
                    list(APPEND THEOREM
                      OwnerInput.Runtime.Fresh.sameIndex OwnerInput.Runtime.Fresh.drop
                      OwnerInput.Runtime.Fresh.controls OwnerInput.Runtime.Fresh.close
                      OwnerInput.Runtime.Fresh.openRead OwnerInput.Runtime.Fresh.continuation
                      OwnerInput.Runtime.Fresh.removed OwnerInput.Runtime.Fresh.run
                      OwnerInput.Runtime.Fresh.sound OwnerInput.Runtime.Fresh.renewed
                      OwnerInput.Runtime.BindingTime.updated OwnerInput.Runtime.BindingTime.controls
                      OwnerInput.Runtime.BindingTime.agreeSave OwnerInput.Runtime.BindingTime.resolved
                      OwnerInput.Runtime.BindingTime.exactValues
                      OwnerInput.Runtime.BindingTime.answers OwnerInput.Runtime.BindingTime.replaced
                      OwnerInput.Runtime.BindingTime.increased OwnerInput.Runtime.BindingTime.newUses
                      OwnerInput.Runtime.BindingTime.pop OwnerInput.Runtime.BindingTime.clear
                      OwnerInput.Runtime.BindingTime.inactive OwnerInput.Runtime.BindingTime.pendingNext
                      OwnerInput.Runtime.BindingTime.unpack OwnerInput.Runtime.BindingTime.permitSave
                      OwnerInput.Runtime.BindingTime.valid OwnerInput.Runtime.BindingTime.eraseOpens
                      OwnerInput.Runtime.BindingTime.sameExecution OwnerInput.Runtime.BindingTime.sameAnswers
                      OwnerInput.Runtime.BindingTime.empty OwnerInput.Runtime.BindingTime.safe
                      OwnerInput.Runtime.BindingTime.interleaved OwnerInput.Runtime.LastUse.pointsInside
                      OwnerInput.Runtime.ElementCall.evaluate OwnerInput.Runtime.ElementCall.reconstruct
                      OwnerInput.Runtime.ElementCall.safe OwnerInput.Runtime.ElementCall.savedCall
                      OwnerInput.Runtime.ElementCall.controls
                      OwnerInput.Runtime.ElementCall.performed OwnerInput.Runtime.ElementCall.matchCaller
                      OwnerInput.Runtime.ElementCall.refusesSkippedCall OwnerInput.Runtime.ElementCall.renew
                      OwnerInput.Runtime.ElementCall.carried OwnerInput.Runtime.BindingTime.skipRows
                      OwnerInput.Runtime.BindingTime.newSlot OwnerInput.Runtime.BindingTime.stored
                      OwnerInput.Runtime.BindingTime.rowCheck OwnerInput.Runtime.BindingTime.startAt
                      OwnerInput.Runtime.BindingTime.initialCopies OwnerInput.Runtime.BindingTime.paired
                      OwnerInput.Runtime.BindingTime.retarget OwnerInput.Runtime.BindingTime.temporary
                      OwnerInput.Runtime.BindingTime.immediate OwnerInput.Runtime.BindingTime.used
                      OwnerInput.Runtime.BindingTime.beyond OwnerInput.Runtime.BindingTime.takenSlot
                      OwnerInput.Runtime.BindingTime.suppliedName OwnerInput.Runtime.BindingTime.span
                      OwnerInput.Runtime.BindingTime.space OwnerInput.Runtime.BindingTime.admitted
                      OwnerInput.Runtime.BindingTime.savedNext OwnerInput.Runtime.BindingTime.scanned
                      OwnerInput.Runtime.BindingTime.within OwnerInput.Runtime.BindingTime.scanAgreement
                      OwnerInput.Runtime.BindingTime.CallerFlow.exactActions
                      OwnerInput.Runtime.BindingTime.CallerFlow.checked
                      OwnerInput.Runtime.BindingTime.CallerFlow.controls
                      OwnerInput.Runtime.BindingTime.DirectStore.canonical
                      OwnerInput.Runtime.BindingTime.DirectStore.resolve
                      OwnerInput.Runtime.BindingTime.DirectStore.loadStore
                      OwnerInput.Runtime.BindingTime.DirectStore.interpret
                      OwnerInput.Runtime.BindingTime.DirectStore.saveSafe
                      OwnerInput.Runtime.BindingTime.DirectStore.reborrowSafe
                      OwnerInput.Runtime.BindingTime.DirectStore.reborrowCases
                      OwnerInput.Runtime.BindingTime.DirectStore.readSafe
                      OwnerInput.Runtime.BindingTime.DirectStore.saveBound
                      OwnerInput.Runtime.BindingTime.DirectStore.advanceBound
                      OwnerInput.Runtime.BindingTime.DirectStore.NameUse.stale
                      OwnerInput.Runtime.BindingTime.DirectStore.NameUse.survives
                      OwnerInput.Runtime.BindingTime.DirectStore.NameUse.later
                      OwnerInput.Runtime.BindingTime.DirectStore.NameUse.neverUsed
                      OwnerInput.Runtime.BindingTime.DirectStore.NameUse.waitRows
                      OwnerInput.Runtime.BindingTime.DirectStore.NameUse.remember
                      OwnerInput.Runtime.BindingTime.DirectStore.NameUse.afterWrite
                      OwnerInput.Runtime.BindingTime.DirectStore.NameUse.afterGuard
                      OwnerInput.Runtime.BindingTime.DirectStore.NameUse.afterTransfer
                      OwnerInput.Runtime.BindingTime.DirectStore.retains
                      OwnerInput.Runtime.BindingTime.DirectStore.allRows
                      OwnerInput.Runtime.BindingTime.DirectStore.projectedStores
                      OwnerInput.Runtime.BindingTime.noInline
                      OwnerInput.Runtime.BindingTime.callPresent OwnerInput.Runtime.BindingTime.declaration
                      OwnerInput.Runtime.BindingTime.checkSites
                      OwnerInput.Runtime.BindingTime.silent OwnerInput.Runtime.BindingTime.reported
                      OwnerInput.Runtime.BindingTime.differentCode OwnerInput.Runtime.BindingTime.stillLive
                      OwnerInput.Runtime.BindingTime.allocated OwnerInput.Runtime.BindingTime.executed
                      OwnerInput.Runtime.BindingTime.acceptedProgram
                      OwnerInput.Runtime.BindingTime.projected OwnerInput.Runtime.BindingTime.connect
                      OwnerInput.Runtime.BindingTime.observed
                      OwnerInput.Runtime.BindingTime.CallerFlow.startWithin
                      OwnerInput.Runtime.BindingTime.CallerFlow.afterSet
                      OwnerInput.Runtime.BindingTime.CallerFlow.afterClear
                      OwnerInput.Runtime.BindingTime.CallerFlow.afterAddress
                      OwnerInput.Runtime.BindingTime.CallerFlow.afterAlias
                      OwnerInput.Runtime.BindingTime.CallerFlow.initialized
                      OwnerInput.Runtime.BindingTime.CallerFlow.loadWithin
                      OwnerInput.Runtime.BindingTime.CallerFlow.viaOwner
                      OwnerInput.Runtime.BindingTime.CallerFlow.guardWithin
                      OwnerInput.Runtime.BindingTime.CallerFlow.nextWithin
                      OwnerInput.Runtime.BindingTime.CallerFlow.resumeRows
                      OwnerInput.Runtime.BindingTime.CallerFlow.progress
                      OwnerInput.Runtime.BindingTime.CallerFlow.everyPrefix
                      OwnerInput.Runtime.BindingTime.CallerFlow.addresses
                      OwnerInput.Runtime.BindingTime.CallerFlow.fromProgram
                      OwnerInput.Runtime.BindingTime.CallerFlow.acceptedFrames
                      OwnerInput.Runtime.BindingTime.CallerFlow.projectedFrames
                      OwnerInput.Runtime.BindingTime.CallerFlow.peel
                      OwnerInput.Runtime.BindingTime.CallerFlow.consumeAtStep
                      OwnerInput.Runtime.BindingTime.CallerFlow.activeLoans
                      OwnerInput.Runtime.BindingTime.CallerFlow.permissionsRemain
                      OwnerInput.Runtime.BindingTime.CallerFlow.applyEffect
                      OwnerInput.Runtime.BindingTime.CallerFlow.thenAssoc
                      OwnerInput.Runtime.BindingTime.CallerFlow.cursorAt
                      OwnerInput.Runtime.BindingTime.CallerFlow.returnsAll
                      OwnerInput.Runtime.BindingTime.CallerFlow.noPending
                      OwnerInput.Runtime.BindingTime.CallerFlow.canRelease
                      OwnerInput.Runtime.BindingTime.CallerFlow.continueAt
                      OwnerInput.Runtime.BindingTime.CallerFlow.reachesRelease
                      OwnerInput.Runtime.BindingTime.CallerFlow.planOf
                      OwnerInput.Runtime.BindingTime.CallerFlow.acceptedHeap
                      OwnerInput.Runtime.BindingTime.CallerFlow.checkedHeaps
                      OwnerInput.Runtime.BindingTime.CallerFlow.projectedHeaps
                      OwnerInput.Runtime.BindingTime.CallerFlow.atAllocation
                      OwnerInput.Runtime.BindingTime.CallerFlow.recordedHeaps
                      OwnerInput.Runtime.BindingTime.CallerFlow.loanCases)
                    if(PREVIOUS_PRICE)
                      list(APPEND THEOREM
                        OwnerInput.Runtime.BindingTime.SavedWord.printed
                        OwnerInput.Runtime.BindingTime.SavedWord.physicalSlots
                        OwnerInput.Runtime.BindingTime.SavedWord.agree
                        OwnerInput.Runtime.BindingTime.SavedWord.uniqueOutput
                        OwnerInput.Runtime.BindingTime.SavedWord.stable
                        OwnerInput.Runtime.BindingTime.SavedWord.retained
                        OwnerInput.Runtime.BindingTime.SavedWord.remainingDisplay
                        OwnerInput.Runtime.BindingTime.SavedWord.connected
                        OwnerInput.Runtime.BindingTime.SavedWord.exported
                        OwnerInput.Runtime.BindingTime.SavedWord.controls
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.classified
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.decoded
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.scheduling
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.supplied
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.deliverable
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.preservesWords
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.progressAt
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.invariantAt
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.reachesEnd
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.safeAt
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.realStep
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.savedOrigin
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.operands
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.progressFor
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.combined
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.recorded
                        OwnerInput.Runtime.BindingTime.SavedWord.Physical.controls)
                    endif()
                  else()
                    set(module "recorded_last_use")
                    set(inputs --record-last-use "${RECORD_ENTRY}")
                    list(APPEND THEOREM
                      OwnerInput.Runtime.LastUse.commuteIndex
                      OwnerInput.Runtime.LastUse.recordWrite OwnerInput.Runtime.LastUse.scanCorrect
                      OwnerInput.Runtime.LastUse.empty OwnerInput.Runtime.LastUse.forward
                      OwnerInput.Runtime.LastUse.pointsInside OwnerInput.Runtime.LastUse.differentCode
                      OwnerInput.Runtime.LastUse.ordered OwnerInput.Runtime.LastUse.allocated
                      OwnerInput.Runtime.LastUse.acceptedProgram OwnerInput.Runtime.LastUse.projected
                      OwnerInput.Runtime.LastUse.connect OwnerInput.Runtime.LastUse.observed)
                  endif()
                else()
                  set(module "recorded_saved")
                  set(inputs --record-saved-element "${RECORD_ENTRY}")
                  list(FIND THEOREM OwnerInput.completeSites after_fits)
                  list(INSERT THEOREM ${after_fits} OwnerInput.fromCompiler)
                  list(FIND THEOREM OwnerInput.missing after_branch)
                  list(INSERT THEOREM ${after_branch} OwnerInput.onBoth OwnerInput.rejectedBranches)
                  list(APPEND THEOREM OwnerInput.Runtime.Saved.different OwnerInput.Runtime.Saved.origin
                    OwnerInput.Runtime.Saved.lastRead OwnerInput.Runtime.Saved.through
                    OwnerInput.Runtime.Saved.sound OwnerInput.Runtime.Saved.projected
                    OwnerInput.Runtime.Saved.observed)
                endif()
              else()
                list(FIND THEOREM OwnerInput.Runtime.Initializer.contract32 initializer)
                list(INSERT THEOREM ${initializer}
                  OwnerInput.Runtime.Lent.targets OwnerInput.Runtime.Lent.callerAndBorrow)
              endif()
            endif()
          endif()
        endif()
      endif()
    endif()
  else()
    set(module "heap")
    set(inputs --heap-permissions "${HEAP_SOURCE}" "${HEAP_DENIED}" "${HEAP_REUSED}" "${HEAP_OUTSIDE}" "${HEAP_CONFLICT}")
    list(APPEND THEOREM
      heapSafety program32 program64 programSafety
      pairsSeparate noActiveBorrow oneReturned eventKeeps foundLive activeGrant activeDrop
      activeEvent activeScalar permissionsSafe permissionProgramSafe permissions32 permissions64
      everyPlan32 everyPlan64 rejectedPermissions
      LoanReport.conflictByte LoanReport.singleClaim LoanReport.findUse LoanReport.siteBinding
      LoanReport.inspectExact LoanReport.diagnosisExact
      LoanReport.reportPermission LoanReport.reportProgram
      LoanReport.locateFirst LoanReport.samePrefix
      LoanReport.markedFirst LoanReport.onlyFirst
      LoanReport.rejectedAtFirst LoanReport.conflictingGrant
      LoanReport.conflictWitness
      LoanReport.reportedConflict LoanReport.recordedProblems
      LoanReport.walkClaims
      LoanReport.accessConflict
      LoanReport.blamesEveryAccess LoanReport.blamedSite LoanReport.recordedSites
      uses32 uses64 inferred32 inferred64 checkedBoundaries conflict32 conflict64
      CopyConflict.protectedAt CopyConflict.earlier CopyConflict.member
      CopyConflict.notProtected CopyConflict.rejects CopyConflict.verified
      CopyConflict.certified CopyConflict.example32 CopyConflict.example64
      CopyConflict.boundaryClaims CopyConflict.absolute CopyConflict.claimDrop
      CopyConflict.nextRow CopyConflict.accessIndex CopyConflict.rowMember
      CopyConflict.picked CopyConflict.firstByte CopyConflict.realized CopyConflict.sharedByte
      CopyConflict.byte32 CopyConflict.byte64
      denied32 denied64 denialSafe
      firstFaultStops faultWitness faultDenies stepMore safeTail faultBlocksMore noSafeExtension
      missingWitness missingDenies reused32 reused64 replacement32 replacement64 reuseSafe
      outside32 outside64 rejectedDenials distinctReasons
      loadCannotStep earlierFault siteCons consumeNext splitFirst
      faultBeforeNext faultAddress noFurther blockedNow liveNotExpired missingInside
      missingNotOutside reasonUnique faultUnique denialUnique stoppedProgress reachedStop
      arrivesAtFault checkedStop resultSafe executedResult resultUnique agrees throughStop
      outcomeHeap32 outcomeHeap64 outcomeDenied32 outcomeDenied64 outcomeReused32
      outcomeReused64 outcomeOutside32 outcomeOutside64 earlierConflictRejected
      fixedTrace sameChecked layout32 layout64
      heapTransition eventStepValid
      replayValid auditSafe heapAccesses rejectedCode heapRejects
      rawBytesRejected heapModelLaws copyByteScanEqual copyByteScanBound copyDisjointOfCheck)
  endif()
  if(FORK_LOANS)
    foreach(name IN ITEMS
        directSummary
        armLogPair
        loggedBound
        OwnerLayout.Initializer.VersionWidth.small OwnerLayout.Initializer.VersionWidth.words
        BranchWords.tagged BranchWords.tag BranchWords.slots BranchWords.lookup
        BranchWords.stepExact BranchWords.armExact BranchWords.nonzero
        BranchWords.combineExact BranchWords.sameCurrent BranchWords.sameTail
        BranchWords.toTable BranchWords.bothPaths BranchWords.controls BranchWords.overflow
        TouchedJoin.onlyAt TouchedJoin.origin TouchedJoin.sameSince TouchedJoin.sameWrites
        TouchedJoin.acceptedArm TouchedJoin.logged TouchedJoin.exactPaths
        TouchedJoin.controls
        ForkEntry.insideAt ForkEntry.elementsFit ForkEntry.fromSite ForkEntry.slotsFit
        ForkEntry.next ForkEntry.position ForkEntry.checked
        BoundedAdmission.monotone BoundedAdmission.one BoundedAdmission.allSteps
        BoundedAdmission.last BoundedAdmission.splitWordsExact
        BoundedAdmission.scopedWordsExact BoundedAdmission.continuation
        BoundedAdmission.tableLoans BoundedAdmission.loans BoundedAdmission.replace
        BoundedAdmission.equivalent BoundedAdmission.Controls.bothWidths
        BoundedAdmission.Controls.controls BoundedAdmission.Controls.staleAlias
        BoundedAdmission.Controls.branchLocals
        ForAnyInput.inputs ForAnyInput.allPaths ForAnyInput.allValues ForAnyInput.projected
        PendingUses.transport PendingUses.discharge PendingUses.cleared
        PendingUses.reduce PendingUses.increase PendingUses.popped
        PendingUses.waitBind PendingUses.waitRead PendingUses.waitStore
        PendingUses.waitRenew PendingUses.canRead PendingUses.reduced
        PendingUses.restSpace PendingUses.increment PendingUses.drain
        PendingUses.attachedLess PendingUses.attachedMore PendingUses.noPending
        PendingUses.nextUse PendingUses.recover PendingUses.iffRequired
        PendingUses.spaceOfArm PendingUses.armCounts PendingUses.fromCheck
        PendingUses.allArms PendingUses.bothLayouts PendingUses.counterCases
        ArmStamps.fitsFrame ArmStamps.idsFit ArmStamps.together ArmStamps.groupBound
        ArmStamps.budget ArmStamps.armCost ArmStamps.charge ArmStamps.addOne
        ArmStamps.paid ArmStamps.enough ArmStamps.exactIncrement ArmStamps.noWrap
        ArmStamps.linked ArmStamps.seen ArmStamps.track ArmStamps.bothArms
        ArmStamps.cleared ArmStamps.nextArm ArmStamps.checkBoth ArmStamps.counters
        ArmStamps.bothWidths ArmStamps.probes
        LiveCounters.room LiveCounters.finiteStep LiveCounters.costStep
        LiveCounters.finiteArm LiveCounters.directPrefix LiveCounters.afterPrefix
        LiveCounters.lateArm LiveCounters.compare LiveCounters.agrees
        LiveCounters.fromCheck LiveCounters.layouts LiveCounters.casesChecked
        CheckedCounters.splitAt CheckedCounters.suffix CheckedCounters.matchArms
        CheckedCounters.replaceLoan CheckedCounters.equalDecision CheckedCounters.sound
        CheckedCounters.programs CheckedCounters.neverStale CheckedCounters.controls
        ClearedTables.noOther ClearedTables.plain ClearedTables.counted ClearedTables.range
        ClearedTables.front ClearedTables.missing ClearedTables.back ClearedTables.append
        ClearedTables.loggedArm ClearedTables.pair ClearedTables.exec ClearedTables.extracts
        ClearedTables.approved ClearedTables.checked ClearedTables.inputs
        ClearedTables.controls
        ForwardLog.recorded ForwardLog.order ForwardLog.bothArms ForwardLog.pushEntries
        ForwardLog.sameEntries ForwardLog.exactRows ForwardLog.clearPush ForwardLog.clearSame
        ForwardLog.putPush ForwardLog.putSame ForwardLog.joinSame ForwardLog.lengthPush
        ForwardLog.recordLength ForwardLog.scanLength ForwardLog.pairLength
        ForwardLog.applyLog ForwardLog.inOrder ForwardLog.checked ForwardLog.inputs
        ForwardLog.controls
        LocalTags.source LocalTags.sites LocalTags.logged LocalTags.both LocalTags.bindingCost
        LocalTags.joinSpace LocalTags.writer LocalTags.origins LocalTags.joinedResult
        LocalTags.fromApproval LocalTags.checked LocalTags.inputs LocalTags.controls
        LogGrowth.oldCell LogGrowth.newCell LogGrowth.requested LogGrowth.reserved LogGrowth.pushed
        LogGrowth.wider LogGrowth.host LogGrowth.counted LogGrowth.range LogGrowth.readCells
        LogGrowth.replay LogGrowth.splice LogGrowth.store LogGrowth.reuse LogGrowth.checked
        LogGrowth.inputs LogGrowth.controls
        Walk.visit Walk.readBack Walk.shorter Walk.cleared
        Walk.unchanged Walk.unseen Walk.refreshed Walk.agrees
        Walk.finished Walk.follows Walk.checked Walk.inputs
        Walk.onePass Walk.direct Walk.accepted Walk.projected
        Walk.controls Fields.sized Fields.room Fields.member
        Fields.range Fields.aligned Fields.access Fields.before
        Fields.tables Fields.erased Fields.named Fields.stable
        Fields.chooseSafe Fields.trace Fields.follow Fields.accepted
        Fields.projected Fields.controls
        Header.restore Header.space Header.positive Header.granted
        Header.refused Header.located Header.serve Header.request
        Header.visitsSafe Header.checked Header.accepted Header.projected
        Header.controls
        Initialize.dead Initialize.unfilled Initialize.stale Initialize.freshBytes
        Initialize.spare Initialize.field Initialize.tables Initialize.accepted
        Initialize.projected Initialize.controls
        Rollback.current Rollback.oldGeneration Rollback.distinct
        Rollback.unchanged Rollback.tickets Rollback.refund Rollback.reused
        Rollback.boundedPeak Rollback.admitted Rollback.failed Rollback.retry
        Rollback.every Rollback.accepted Rollback.projected Rollback.controls
        Relocate.reset Relocate.address Relocate.read Relocate.lastByte
        Relocate.allocated Relocate.copied Relocate.grow Relocate.stored
        Relocate.decode Relocate.loaded Relocate.readBack Relocate.splitRange
        Relocate.complete Relocate.lifetime Relocate.follows Relocate.accepted
        Relocate.projected Relocate.controls
        Replace.stale Replace.final Replace.other Replace.exactBytes
        Replace.replaced Replace.trans Replace.closing Replace.closeOwn
        Replace.publish Replace.issued Replace.success Replace.denial
        Replace.acceptedGrant Replace.safe Replace.cleanup Replace.follows
        Replace.accepted Replace.projected Replace.controls
        ObservedJoin.permission ObservedJoin.ordered ObservedJoin.expired
        ObservedJoin.each ObservedJoin.decoded ObservedJoin.checked
        ObservedJoin.recorded ObservedJoin.projected
        ActualAccess.included ActualAccess.complete ActualAccess.verified
        ActualAccess.uniform ActualAccess.recorded ActualAccess.projected
        ActualAccess.controls Immediate.controls Immediate.path
        Immediate.lastUse Immediate.projected
        Continuation.hasGrant Continuation.restore Continuation.allTails
        Continuation.projected Continuation.visible Continuation.safeAccess
        Continuation.valid Continuation.readHere Continuation.acceptedTail
        Continuation.tails Continuation.controls)
      list(APPEND THEOREM "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.${name}")
    endforeach()
    set(positions initRows readRows localRows argRows callRows portion)
    if(GUARDED_OFFER OR GUARDED_SEQUENCE)
      list(APPEND positions transferSpan segments)
    endif()
    list(APPEND positions predicate simple)
    if(GUARDED_OFFER OR GUARDED_SEQUENCE)
      list(APPEND positions originalPosition guardWidths)
    endif()
    list(APPEND positions extract agreesWithFrame compared captured controls)
    foreach(name IN LISTS positions)
      list(APPEND THEOREM "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.PhysicalPosition.${name}")
    endforeach()
    foreach(name IN ITEMS marking scanWriters represents permissionAfter
        nonzero hasWrite tagDecision namedWriter chosenName observedTag renewed
        emptyAtZero positive stamped tagShape saved laterUse checked projected)
      list(APPEND THEOREM "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.RenewedAccess.${name}")
    endforeach()
  endif()
  if(LAST_READER AND (COPY_ARRAYS OR LOCAL_ARRAYS OR GUARD_ARRAYS))
    list(APPEND inputs --admit-arrays ${COPY_ARRAYS} ${LOCAL_ARRAYS} ${GUARD_ARRAYS})
    set(scope "OwnerInput.Runtime.BindingTime.SavedWord.Restore.Lifetime.OwnerLayout.Physical.Copies")
    foreach(name IN ITEMS Startup.exact Imported.resolved Imported.returns Imported.selected
        sameReview sameCalls inspectReview atPrefix disjoint
        saved operands returns resume allCalls beforeCall included withHeap
        callPrices sameWord wrongTarget replaceLists lowerPrices changeInputs
        privateRoute checkStatements afterPrefix routesOf originalPrices
        rightArg readAction writeAction suffix beforeTemps prefixShapes
        expandsShapes originalOperands twoStores originalWrite temporary
        originalStart originalFlag Witness.writesWithin Witness.takeStep
        Witness.takeCall Witness.plainForm Witness.plainStep Witness.lineStep
        Witness.mapped Witness.armLarger Witness.armStep distance skipEffect
        Witness.passJump Witness.comparison Witness.simpleHead Witness.finish
        Witness.run shapeCount corresponds okFill forValues ordinaryRun
        loadAt transferRun lineRun armRun stmtRun bodyRun equalRuns allOutcomes
        decline selected accepted Sites.applyView Sites.fromSteps Sites.atPrefix
        Sites.visitPrefix Sites.splitAtPair Sites.checkedAt Sites.atPair
        Sites.Context.noMore Sites.Context.stay Sites.Context.continueWith
        Sites.Context.earlier Sites.Context.extendsLog Sites.Context.simple
        Sites.Context.moved Sites.Context.sameChange Sites.Context.bind
        Sites.Context.join Sites.Context.line Sites.Context.arm Sites.Context.statement
        Sites.Context.body Sites.Context.allSites Sites.complete Sites.reuse
        GuardEntries.copyArm.exact GuardEntries.AtRows.lines GuardEntries.AtRows.stream
        GuardEntries.AtRows.cursor GuardEntries.checkedCall GuardEntries.decisionsTotal
        GuardEntries.InitialPrices.guards GuardEntries.linked GuardEntries.skippedSource
        Decisions.fresh Decisions.inspect Decisions.skippedWrite Decisions.retires
        Decisions.remainsDead Decisions.addressOf Decisions.follow Decisions.sound Decisions.review.putLiteral
        Decisions.review.address Decisions.review_writesFor Decisions.samePrices Decisions.prices
        Decisions.oneGuarded Decisions.scalarStep Decisions.alignedSteps
        Decisions.staysDead Decisions.effect Decisions.writeSite Decisions.readSite
        Decisions.tally Decisions.tickets Decisions.surrounds Decisions.safe Decisions.again)
      list(APPEND THEOREM "${scope}.${name}")
    endforeach()
    list(LENGTH COPY_ARRAYS helper_count)
    set(index 0)
    foreach(source IN LISTS COPY_ARRAYS LOCAL_ARRAYS)
      foreach(bits IN ITEMS 32 64)
        foreach(name IN ITEMS projection checked program prices)
          list(APPEND THEOREM "${scope}.Program${index}.${name}${bits}")
        endforeach()
        if(index LESS helper_count)
          list(APPEND THEOREM "${scope}.Program${index}.helpers${bits}")
          list(APPEND THEOREM "${scope}.Program${index}.changed${bits}")
        endif()
      endforeach()
      if(index LESS helper_count)
        foreach(name IN ITEMS direct32 direct64 execution32 execution64
            total32 total64 reused32 reused64)
          list(APPEND THEOREM "${scope}.Program${index}.${name}")
        endforeach()
      endif()
      math(EXPR index "${index} + 1")
    endforeach()
    foreach(source IN LISTS GUARD_ARRAYS)
      foreach(name IN ITEMS reviewBoth entry32 protected32 entry64 protected64
          caller32 storage32 caller64 storage64)
        list(APPEND THEOREM "${scope}.Program${index}.${name}")
      endforeach()
      math(EXPR index "${index} + 1")
    endforeach()
  endif()
endif()

function(audit_module)
  if(HEAP_SOURCE OR INFER_SOURCE OR RECORD_ENTRY)
    set(expected "")
    foreach(name IN LISTS THEOREM)
      list(APPEND expected "'${name}' does not depend on any axioms")
    endforeach()
    list(JOIN expected "\n" expected)
  endif()
  set(output "${CMAKE_CURRENT_BINARY_DIR}/${module}.lean")
  execute_process(COMMAND "${CHECKER}" ${mutations} "${ROOT}" ${inputs}
    OUTPUT_FILE "${output}" RESULT_VARIABLE status)
  if(NOT status STREQUAL "0")
    file(READ "${output}" detail)
    message(FATAL_ERROR "Proof export failed (${status})\n${detail}")
  endif()
  # Check the public CLI's ordered roots against this export and CMake's
  # expectation. Lean and both Tower replays still check the proof below.
  if(ENTRY_CHECKS AND (inputs STREQUAL "--infer-heap;${INFER_SOURCE}"
      OR mode STREQUAL "--export-entry" OR mode STREQUAL "--export-library"
      OR mode STREQUAL "--active-slots" OR mode STREQUAL "--active-entry"))
    file(WRITE "${output}.expected" "${expected}\n")
    execute_process(COMMAND "${ENTRY_CHECKS}" "${output}" "${output}.expected" ${inputs}
      COMMAND_ERROR_IS_FATAL ANY)
    file(REMOVE "${output}.expected")
  endif()
  set(compile_args)
  if(REPLAY OR EXPORT_FRAMES)
    set(compile_args -o "${module}.olean")
  endif()
  execute_process(COMMAND "${CMAKE_COMMAND}" -E env "LEAN_PATH=${CMAKE_CURRENT_BINARY_DIR}"
    "${LEAN}" ${compile_args} "${output}" RESULT_VARIABLE status
    OUTPUT_VARIABLE report ERROR_VARIABLE diagnostics OUTPUT_STRIP_TRAILING_WHITESPACE)
  if(NOT status STREQUAL "0" OR NOT report STREQUAL expected)
    message(FATAL_ERROR "Lean audit failed (${status})\n${report}\n${diagnostics}")
  endif()
  message(STATUS "${report}")
  if(REPLAY)
    set(names "${THEOREM}")
    if(THEOREM STREQUAL "four_parts")
      list(APPEND names next_revision atomic_publication)
    endif()
    execute_process(COMMAND "${CMAKE_COMMAND}" -E env "LEAN_PATH=${CMAKE_CURRENT_BINARY_DIR}"
      "${EXPORTER}" "${module}" -- ${names}
      OUTPUT_FILE "${module}.ndjson" COMMAND_ERROR_IS_FATAL ANY)
    foreach(jobs IN ITEMS 1 4)
      execute_process(COMMAND "${CMAKE_COMMAND}" -E env "IN=${module}.ndjson"
        "TOWER_LEAN_JOBS=${jobs}" "${REPLAY}" --require-theorems ${names}
        OUTPUT_FILE "${module}.${jobs}.tower.out" COMMAND_ERROR_IS_FATAL ANY)
    endforeach()
    execute_process(COMMAND "${CMAKE_COMMAND}" -E compare_files
      "${module}.1.tower.out" "${module}.4.tower.out" COMMAND_ERROR_IS_FATAL ANY)
  endif()
endfunction()

audit_module()
# The export audit imports the just-checked definitions. Keep it in the
# same test so a stale module or concurrently running test cannot supply them.
function(audit_frames module mode frames borrowed_frames)
  set(inputs ${mode} ${frames})
  set(THEOREM ${entry_rules})
  foreach(name IN ITEMS ordered atStore placedSteps single followAssigned)
    list(APPEND THEOREM "OwnerInput.Runtime.ReadOrigin.${name}")
  endforeach()
  foreach(name IN ITEMS equal allChoices together controls)
    list(APPEND THEOREM "OwnerInput.Runtime.Initializer.Renaming.${name}")
  endforeach()
  foreach(name IN ITEMS checks advance requests acceptedActions count layout paired equal permuted stillWrong)
    list(APPEND THEOREM "OwnerInput.Runtime.Initializer.Rewrite.${name}")
  endforeach()
  foreach(name IN ITEMS checked word installed preserved arguments connected)
    list(APPEND THEOREM "${scope}.Parameters.${name}")
  endforeach()
  foreach(name IN ITEMS applied kept atUse fromHeader Exit.wordSlot Exit.stored
      Exit.other Exit.placed Exit.assigned Exit.nullResult Exit.closes Exit.actualSlots
      Exit.sound atEnd Start.across Start.flagSize Start.bind Start.owner Start.throughReturn
      Filling.outside Filling.together Filling.part Filling.loaded Filling.branchKeeps
      Filling.decoded Filling.initializeHeap Transfer.confine Transfer.saved Transfer.keep Transfer.copied
      Transfer.checkedCopy Transfer.allCopies Transfer.sound Transfer.borrowed Transfer.verified Transfer.agree
      BorrowedHelper.selected BorrowedHelper.rootWord BorrowedHelper.supplied BorrowedHelper.window BorrowedHelper.verified
      BorrowedHelper.resume BorrowedHelper.borrowedStep
      BorrowedHelper.During.blocked BorrowedHelper.During.exchange
      BorrowedHelper.During.all BorrowedHelper.During.controls
      BorrowedHelper.sequence BorrowedHelper.sound BorrowedHelper.linked BorrowedHelper.agree
      Link.resolve Link.tagged Link.resolveLocal Link.rebuilds Link.checked
      Provenance.align Provenance.unambiguous Provenance.noSwitch
      Provenance.armRows Provenance.callRows Provenance.oneArm Provenance.canonicalTest Provenance.writtenCount
      Provenance.Inline.initInstructions Provenance.Inline.directInstructions Provenance.Inline.fromInputs Provenance.Inline.onSamples
      Link.reads Link.unpack Link.contract
      Link.Structural.independent Link.fromEntry Link.directContract Link.directEntry Link.directOnSamples
      Incoming.digits Incoming.sameByte Incoming.enter Incoming.offset Incoming.initialized
      Actual.Frame.self Actual.Frame.trans Actual.Frame.word Actual.Frame.mounted
      Actual.readBack Actual.separate Actual.permitted Actual.Frame.store Actual.initialized
      Actual.scalar Actual.retain Actual.localRead Actual.copied Actual.checkedCopy Actual.unchanged Actual.finish
      Actual.entry Actual.linked Actual.execute
      Suspended.intact Suspended.prepared Suspended.resume Suspended.part Suspended.join
      Suspended.replicate Suspended.move Suspended.transport Suspended.borrowed
      Suspended.allSites Suspended.sequence Suspended.directSites Suspended.directEnd
      Suspended.noHelpers Suspended.directPermits Suspended.inlinePlaced Suspended.helperPlacement Suspended.helperPlaced
      Suspended.transfers Suspended.applies
      Resumed.cleaned Resumed.joined Resumed.onlyWrites Resumed.onlyMoves Resumed.traceClean Resumed.tracePair
      Resumed.cleanupStep Resumed.cleanup Resumed.projectPast Resumed.eraseFrame Resumed.protectedHeap
      Resumed.noResize Resumed.unusable Resumed.finishTail Resumed.noRevival Resumed.safeTrace
      Resumed.exactEvents Resumed.exactBlocks Resumed.exactState Resumed.lifetime Resumed.recordedLifetime
      Output.covers Output.sound
      BeginOwner.receive BeginOwner.inputsWrite BeginOwner.inputsEvent BeginOwner.advance
      BeginOwner.perform BeginOwner.tested BeginOwner.part BeginOwner.enterBody BeginOwner.verified EndOwner.stored
      EndOwner.freed EndOwner.closes EndOwner.heapFill EndOwner.heapMoves EndOwner.transfer
      EndOwner.protectedCall EndOwner.retired EndOwner.inlineEffects EndOwner.completed EndOwner.runLoaded EndOwner.verified
      Resumed.returnedOnly Resumed.shrink Resumed.lower Resumed.handoff Resumed.checkedBody
      Resumed.directCall Resumed.fromSamples Resumed.single
      Resumed.pair Resumed.balanced
      Resumed.finalState Resumed.progress Resumed.allCalls Resumed.memorySafe
      Resumed.callerPath
      Resumed.noStaleSlots Resumed.observed Resumed.allOutcomes
      Resumed.verifiedOutput Resumed.allAccess Resumed.measuredReads
      Provenance.source Provenance.noPrevious Provenance.begins Provenance.passed
      Provenance.forwarded Provenance.filled Provenance.initSplit Provenance.suffixEmpty
      Provenance.missesEmpty Provenance.throughIndex Provenance.writePrefix
      Provenance.atEntry Provenance.checkedStores Provenance.current
      Provenance.uniqueIdentity Provenance.noSubstitution Provenance.armOrigin Provenance.guardOrigin
      Provenance.resumeOrigin Provenance.checkedChild Provenance.invokeTraced Provenance.sameCall
      Provenance.present Provenance.suppliedPair Provenance.helperOrigin Provenance.atChild
      Provenance.revoke Provenance.lastUse Provenance.outsideChild
      Provenance.AtSite.reclaim Provenance.AtSite.refresh Provenance.FromAllocation.issuedHeap
      Provenance.stillInitialized Provenance.Path.owner Provenance.Path.entry Provenance.Path.single
      Provenance.sameReturn Provenance.FromAllocation.replace Provenance.Repeated.empty
      Provenance.Repeated.one Provenance.Repeated.replace Provenance.SiteRun.terminal
      Provenance.traced Provenance.RerunPath.run Provenance.tracedRerun Provenance.SiteRun.rerun
      Provenance.across Provenance.inlineSites Provenance.everySite
      Provenance.skipped Provenance.onReturn Provenance.alignArms
      Provenance.fromChild Provenance.Path.sampled
      Provenance.guardLog Provenance.chosenValue Provenance.recordedMoves Provenance.appendActions
      Provenance.initActions Provenance.moveActions Provenance.noEvents Provenance.firstWrites
      Provenance.exactRelease Provenance.sampledExecution
      Provenance.SampledPath.rowsAndLengths Provenance.SampledExecution.rerun
      Provenance.sitesEqual Provenance.onlyArms
      Provenance.Path.directOps Provenance.Path.directLogs Provenance.inlineRelease Provenance.inlineArguments
      Provenance.uniqueGate Provenance.gateAgrees
      Provenance.visitGate Provenance.Startup.follows Provenance.Startup.all Provenance.Startup.visits
      Provenance.Startup.reads Provenance.Startup.recorded
      Provenance.Startup.protectedDirect Provenance.Startup.protectedPrivate Provenance.Startup.origins
      Provenance.Startup.everyOrigin Provenance.Startup.recordedOrigin Provenance.dispatches Provenance.allCalls
      Provenance.refineVisits Provenance.allAllocations Provenance.reads
      Provenance.anchored Provenance.Visit.rerun Provenance.AllCalls.rerun Provenance.Anchored.rerun
      Provenance.emptyHeap Provenance.emptyPost Provenance.issued
      Provenance.higher Provenance.increasing Provenance.once Provenance.misses Provenance.noStorage
      Provenance.discipline Provenance.replayOrder Provenance.newOffer Provenance.refusesOld
      Provenance.normalize Provenance.sameRun
      EndOwner.apartEvent EndOwner.apartFill EndOwner.apartMoves EndOwner.apartTrace
      BorrowedHelper.During.HandedBack.joined BorrowedHelper.During.joined
      BorrowedHelper.During.filled BorrowedHelper.During.prepared BorrowedHelper.During.complete
      Provenance.Startup.sameStore Provenance.Startup.sameSource Provenance.Startup.readOne
      Provenance.Startup.retargetArgs Provenance.Startup.stableHeap
      Provenance.Startup.stableSupply Provenance.Startup.anyStore Provenance.Startup.anyStartup
      Provenance.Startup.reuseReturns Provenance.Startup.changedSafe
      Provenance.Startup.ReadyCaller.change Provenance.Startup.Visits.withCallerState
      Provenance.Startup.changeVisit Provenance.Startup.noneReturns Provenance.Startup.someReturns
      Provenance.Startup.compareOutcomes Provenance.Startup.reuseOne
      Provenance.Startup.allocationAtEnd Provenance.Startup.Recycled.terminal
      Provenance.Startup.FinalUse.retainsWord Provenance.Startup.Recycled.unique
      Provenance.Startup.permissionSuffix Provenance.Startup.returnSchedule
      Provenance.Startup.recycledSafe Provenance.Startup.granted Provenance.Startup.allSeeds
      Provenance.Startup.anyReturn Provenance.Startup.anyChange Provenance.Startup.shadowArgs
      Provenance.Startup.shadowRows Provenance.Startup.frameTransport
      Provenance.Startup.findRelease Provenance.Startup.retiredAfter Provenance.Startup.allIssued
      Provenance.Startup.ended Provenance.Startup.universal Provenance.Startup.nested
      Link.firstLiteral Link.firstLiteralFits Link.changed
      Provenance.Startup.wordRun Provenance.Startup.appendWalk Provenance.Startup.runSeries
      Provenance.Startup.repeated Provenance.Startup.inputEvidence Provenance.Startup.agreeInputs
      Provenance.Inline.Projection.sound Provenance.Inline.Projection.admitted
      Provenance.Borrowed.Projection.used Provenance.Borrowed.Projection.unused
      Provenance.Borrowed.Projection.sound Provenance.Borrowed.Projection.admitted
      Provenance.AtBorrow.prepend Provenance.SampledPath.usedAt
      Provenance.Visit.usedAt Provenance.Borrowed.Projection.granted
      Provenance.throughBorrow Provenance.Stored.agree Provenance.childEffect
      Provenance.Effect.length Provenance.pendingWords Provenance.Borrowed.Projection.wordAt
      Provenance.selectedSlots Provenance.Borrowed.Projection.slots Provenance.Borrowed.Projection.exactHandoff
      Provenance.Borrowed.Projection.sites Provenance.Borrowed.Projection.allSites
      Provenance.Startup.orderedCommand Provenance.Startup.orderedPositions
      Provenance.Startup.Positions.selected Provenance.Startup.recordedPositions
      Provenance.Borrowed.Projection.knownPrefix Provenance.Borrowed.readPast Provenance.Borrowed.readPart
      Provenance.Borrowed.slice Provenance.Borrowed.Projection.within Provenance.Borrowed.Projection.atOffset
      Provenance.Borrowed.Projection.locate
      Provenance.Borrowed.Projection.recordedSites
      Provenance.Borrowed.ScalarPosition.Words.more
      Provenance.Borrowed.ScalarPosition.Words.stores
      Provenance.Borrowed.ScalarPosition.Words.moves
      Provenance.Borrowed.ScalarPosition.Words.granted
      Provenance.Borrowed.ScalarPosition.Words.walk
      Provenance.Borrowed.ScalarPosition.Words.same
      Provenance.Borrowed.ScalarPosition.encoded
      Provenance.Borrowed.ScalarPosition.eventCursor
      Provenance.Borrowed.ScalarPosition.row
      Provenance.Borrowed.ScalarPosition.indexAfter
      Provenance.Borrowed.ScalarPosition.indexed
      Provenance.Borrowed.ScalarPosition.serialized
      Provenance.Borrowed.ScalarPosition.paired
      Provenance.Borrowed.selectedPrefix
      Provenance.Borrowed.Projection.recordedBytes
      Provenance.Borrowed.Projection.measured)
    list(APPEND THEOREM "${scope}.Exports.${name}")
  endforeach()
  if(mode STREQUAL "--export-entry" OR mode STREQUAL "--export-library")
    # The public command has no table of expected outputs.
    list(REMOVE_ITEM THEOREM "${scope}.Exports.Output.covers" "${scope}.Exports.Output.sound"
      "${scope}.Exports.Resumed.verifiedOutput" "${scope}.Exports.Resumed.allAccess")
  endif()
  if(mode STREQUAL "--export-library")
    list(APPEND THEOREM "${scope}.Exports.Resumed.library")
  endif()
  set(index 0)
  while(frames)
    list(POP_FRONT frames source symbol)
    list(FIND borrowed_frames "${source}" borrowed)
    set(fn "${scope}.Exports.Function${index}")
    foreach(prefix IN ITEMS "" "Printed.")
      foreach(width IN ITEMS Narrow Wide)
        set(case "${fn}.${prefix}${width}")
        list(APPEND THEOREM "${case}.safe")
        if(borrowed EQUAL -1)
          list(APPEND THEOREM "${case}.onOperands")
        endif()
        list(APPEND THEOREM "${case}.resolved" "${case}.bindings")
        if(NOT borrowed EQUAL -1)
          list(APPEND THEOREM "${case}.loaded" "${case}.aligned" "${case}.typedArms" "${case}.malformed")
        endif()
        list(APPEND THEOREM "${case}.controls")
      endforeach()
      if(mode STREQUAL "--export-library")
        if(NOT borrowed EQUAL -1)
          list(APPEND THEOREM "${fn}.${prefix}Narrow.onGate" "${fn}.${prefix}Wide.onGate")
        endif()
        foreach(width IN ITEMS Narrow Wide)
          set(case "${fn}.${prefix}${width}")
          list(APPEND THEOREM "${case}.callerContract")
          if(NOT borrowed EQUAL -1)
            list(APPEND THEOREM "${case}.callerGate" "${case}.clientHelpers")
          endif()
          list(APPEND THEOREM "${case}.sharedCalls" "${case}.rejectsClient")
        endforeach()
        continue()
      endif()
      foreach(width IN ITEMS Narrow Wide)
        set(case "${fn}.${prefix}${width}")
        list(APPEND THEOREM "${case}.result" "${case}.replay")
        if(borrowed EQUAL -1)
          list(APPEND THEOREM "${case}.lifetime" "${case}.recordedLifetime")
          list(APPEND THEOREM "${case}.body" "${case}.directLifetime" "${case}.startupCalls"
            "${case}.allShared" "${case}.sharedReplay" "${case}.recordedCalls"
            "${case}.allOrigins" "${case}.repeatedCalls" "${case}.measuredOrigins"
            "${case}.noMissing" "${case}.noWrongTarget")
        endif()
        if(NOT borrowed EQUAL -1)
          list(APPEND THEOREM "${case}.privateCall" "${case}.suspendedCalls"
            "${case}.everyArgument" "${case}.everyStore" "${case}.onGate" "${case}.originOfCalls"
            "${case}.allocations" "${case}.actualArguments" "${case}.allOrigins" "${case}.repeatedCalls"
            "${case}.measuredOrigins" "${case}.helperCalls" "${case}.measuredHelpers"
            "${case}.checkedReruns" "${case}.allOffers" "${case}.safeNestedCalls"
            "${case}.everyRelease" "${case}.recordedReleases" "${case}.withoutStorage")
        endif()
        if(mode STREQUAL "--export-entry")
          continue()
        endif()
        list(APPEND THEOREM "${case}.allOutcomes")
        if(borrowed EQUAL -1)
          list(APPEND THEOREM "${case}.replacedIndex")
        endif()
        list(APPEND THEOREM "${case}.throughStartup" "${case}.observedRun" "${case}.alteredHistory"
          "${case}.rejectRetired")
        if(NOT borrowed EQUAL -1)
          list(APPEND THEOREM "${case}.reuse")
          if(index GREATER_EQUAL 5)
            list(APPEND THEOREM "${case}.wrongOperands")
          endif()
        endif()
      endforeach()
    endforeach()
    list(APPEND THEOREM "${fn}.Narrow.same" "${fn}.Wide.same")
    if(NOT mode STREQUAL "--export-library")
      list(APPEND THEOREM "${fn}.Narrow.both" "${fn}.Narrow.bothEdited" "${fn}.Wide.both" "${fn}.Wide.bothEdited")
    endif()
    if(mode STREQUAL "--audit-entry" AND index EQUAL 1 AND symbol STREQUAL "forward")
      foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
        list(APPEND THEOREM "${fn}.${target}.sameOutput" "${fn}.${target}.changedSource")
      endforeach()
      list(APPEND THEOREM "${fn}.agreeOnlyOnBoth")
    endif()
    math(EXPR index "${index} + 1")
  endwhile()
  audit_module()
endfunction()

if(LAST_READER AND EXPORT_FRAMES)
  audit_frames(exported_frames --audit-entry "${EXPORT_FRAMES}" "${BORROWED_FRAMES}")
  audit_frames(exported_library --export-library "${LIBRARY_FRAMES}" "${LIBRARY_HELPER}")
  audit_frames(exported_inventory --export-entry
    "${INVENTORY_FRAME};${SENSOR_FRAME};${READBACK_FRAME};${ASSIGNMENT_FRAME}"
    "${INVENTORY_FRAME};${READBACK_FRAME}")
  # Check the four exports against independently specified answers.
  set(module inventory_answers)
  set(inputs --entry-answers)
  set(THEOREM "${scope}.Exports.Provenance.Controls.stale"
    "${scope}.Exports.Provenance.Controls.changedOnlyIdentity")
  foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
    list(APPEND THEOREM "${scope}.Exports.Function0.${target}.inventory"
      "${scope}.Exports.Function0.${target}.rejectRetired"
      "${scope}.Exports.Function0.${target}.releasesOnce"
      "${scope}.Exports.Function0.${target}.noInventory"
      "${scope}.Exports.Function0.${target}.retry"
      "${scope}.Exports.Function0.${target}.armControls"
      "${scope}.Exports.Function0.${target}.callControls"
      "${scope}.Exports.Function0.${target}.storeControls"
      "${scope}.Exports.Function0.${target}.exitControls"
      "${scope}.Exports.Function0.${target}.gateControls"
      "${scope}.Exports.Function0.${target}.reachesHelper" "${scope}.Exports.Function0.${target}.prefixChanges")
  endforeach()
  foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
    list(APPEND THEOREM "${scope}.Exports.Function1.${target}.sensorReadings")
  endforeach()
  list(APPEND THEOREM "${scope}.Exports.Function2.ReverseProbe.distinctRead"
    "${scope}.Exports.Function2.ReverseProbe.reached")
  foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
    list(APPEND THEOREM "${scope}.Exports.Function2.${target}.readback"
      "${scope}.Exports.Function2.${target}.overlapControls"
      "${scope}.Exports.Function2.${target}.refreshControls"
      "${scope}.Exports.Function2.${target}.reachesHelper"
      "${scope}.Exports.Function2.${target}.swappedGuard" "${scope}.Exports.Function2.${target}.sameAnswer"
      "${scope}.Exports.Function2.${target}.duplicateCopies")
  endforeach()
  list(APPEND THEOREM "${scope}.Exports.Provenance.Startup.planned" "${scope}.Exports.Provenance.Startup.mixed")
  foreach(index IN ITEMS 0 2)
    foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
      list(APPEND THEOREM "${scope}.Exports.Function${index}.${target}.mixedOffers")
    endforeach()
  endforeach()
  foreach(result IN ITEMS previousIndex assignmentTarget)
    foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
      list(APPEND THEOREM "${scope}.Exports.Function3.${target}.${result}")
    endforeach()
  endforeach()
  foreach(result IN ITEMS assignedBounds assignedGuard assignedAnswer bothIndices
      appendEmpty sameRead queryAt touched visitMoves deliveredOperands deliveredMoves executed)
    list(APPEND THEOREM "${scope}.Exports.Provenance.Startup.${result}")
  endforeach()
  foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
    list(APPEND THEOREM "${scope}.Exports.Function3.${target}.bothWords"
      "${scope}.Exports.Function3.${target}.actualTrace")
  endforeach()
  foreach(result IN ITEMS successful stillRevoked sameAddress filter returned twice)
    list(APPEND THEOREM "${scope}.Exports.Provenance.Startup.Reuse.${result}")
  endforeach()
  foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
    list(APPEND THEOREM "${scope}.Exports.Function3.${target}.acceptedTwice")
  endforeach()
  foreach(result IN ITEMS deniedOne pairAt retryOne)
    list(APPEND THEOREM "${scope}.Exports.Provenance.Startup.Reuse.${result}")
  endforeach()
  foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
    list(APPEND THEOREM "${scope}.Exports.Function3.${target}.staleThenFresh")
  endforeach()
  list(APPEND THEOREM "${scope}.Exports.Provenance.Startup.Series.after"
    "${scope}.Exports.Provenance.Startup.Reuse.triple")
  foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
    list(APPEND THEOREM "${scope}.Exports.Function3.${target}.linkedThree")
  endforeach()
  list(APPEND THEOREM "${scope}.Exports.Provenance.Startup.Series.responsesFor")
  list(APPEND THEOREM
    ActiveView.fits
    ActiveView.total
    OwnerExit.actual
    OwnerExit.tailPlan
    OwnerExit.total
    ActiveView.beforeTail
    ActiveView.owner
    ActiveView.filledEvents
    ActiveView.laterEvents
    ActiveView.granted
    ActiveView.checked
    ActiveInventory.narrow
    ActiveInventory.wide
    "${scope}.Exports.Active.staged"
    "${scope}.Exports.Active.owner"
    "${scope}.Exports.Active.linked"
    "${scope}.Exports.Active.observed"
    "${scope}.Exports.Active.rejectsCapacity"
    "${scope}.Exports.Active.decisionAt"
    "${scope}.Exports.Active.Example.applies"
    "${scope}.Exports.Active.Example.both"
    "${scope}.Exports.Active.Example.realized"
    "${scope}.Exports.Active.Example.fixtures"
    "${scope}.Exports.Active.Example.samples"
    "${scope}.Exports.Active.Example.rejectsSlots"
    "${scope}.Exports.Active.stageFrame"
    "${scope}.Exports.Active.Owner.testFrame"
    "${scope}.Exports.Active.Owner.sendFrame"
    "${scope}.Exports.Active.receiveFrame"
    "${scope}.Exports.Active.routeFrames"
    "${scope}.Exports.Active.routeMounted"
    "${scope}.Exports.Active.choose"
    "${scope}.Exports.Active.performs"
    "${scope}.Exports.Active.discharged"
    "${scope}.Exports.Active.Example.stagedWords"
    "${scope}.Exports.Active.Example.sentWords"
    "${scope}.Exports.Active.Example.held"
    "${scope}.Exports.Active.Example.client"
    "${scope}.Exports.Active.Example.bothClients"
    ActiveView.prefixApart
    ActiveView.heldSuffix
    ActiveView.restorePrefix
    ActiveView.suffixKept
    ActiveView.suffixBoundary
    ActiveView.exactGuard
    ActiveView.boundaryControls
    ActiveView.rejoined
    ActiveView.resumed
    ActiveView.scopedRights
    ActiveView.allPermissions
    "${scope}.Exports.Active.Example.fillFrame"
    "${scope}.Exports.Active.Example.prepare"
    "${scope}.Exports.Active.Example.starts"
    "${scope}.Exports.Active.Example.bothStarts"
    "${scope}.Exports.Active.Example.inventoryClient"
    "${scope}.Exports.Active.Example.bothInventory"
    "${scope}.Exports.Active.Staged.scoped"
    "${scope}.Exports.Active.Example.scopedClient"
    "${scope}.Exports.Active.Example.bothScopedClients"
    "${scope}.Exports.Active.Example.ownerProbe"
    "${scope}.Exports.Active.Example.probed"
    "${scope}.Exports.Active.Example.bothProbed"
    "${scope}.Exports.Active.Example.observation"
    "${scope}.Exports.Active.Example.measured"
    "${scope}.Exports.Active.Example.bothMeasured"
    "${scope}.Exports.Active.Example.inPlace"
    "${scope}.Exports.Active.Example.Pairs.checks"
    "${scope}.Exports.Active.Example.Pairs.paths"
    "${scope}.Exports.Active.Example.Pairs.bothPaths"
    "${scope}.Exports.Active.Example.Pairs.ExitSlots.slots"
    "${scope}.Exports.Active.Example.Pairs.ExitSlots.endings"
    "${scope}.Exports.Active.Example.Pairs.ExitSlots.reloaded"
    "${scope}.Exports.Active.Example.Pairs.ExitSlots.retired"
    "${scope}.Exports.Active.Example.Pairs.ExitSlots.oversized"
    "${scope}.Exports.Active.Example.Pairs.ExitSlots.physical"
    "${scope}.Exports.Active.Example.Pairs.ExitSlots.fromStaged"
    "${scope}.Exports.Active.Example.Pairs.ExitSlots.bothWidths"
    "${scope}.Exports.Active.Example.Pairs.ExitSlots.bothProbes"
    "${scope}.Exports.Active.Example.Pairs.stageKeep"
    "${scope}.Exports.Active.Example.Pairs.testKeep"
    "${scope}.Exports.Active.Example.Pairs.sendKeep"
    "${scope}.Exports.Active.Example.Pairs.routeKeep"
    "${scope}.Exports.Active.Example.Pairs.helperResident"
    "${scope}.Exports.Active.Example.Pairs.stagedReady"
    "${scope}.Exports.Active.Example.Pairs.agreedOwnerExit"
    "${scope}.Exports.Active.Example.Pairs.childOwnerExit"
    "${scope}.Exports.Active.Example.Pairs.ExitSlots.afterHelper"
    "${scope}.Exports.Active.Example.Pairs.childWindow"
    "${scope}.Exports.Active.Example.Pairs.concrete"
    "${scope}.Exports.Active.Example.Pairs.resumeOwner"
    "${scope}.Exports.Active.Example.Pairs.installs"
    "${scope}.Exports.Active.Example.Pairs.valuesFit"
    "${scope}.Exports.Active.Example.Pairs.initializerSlots"
    "${scope}.Exports.Active.Example.Pairs.fitsGrant"
    "${scope}.Exports.Active.Example.Pairs.resultGrant"
    "${scope}.Exports.Active.Example.Pairs.runStock"
    "${scope}.Exports.Active.Example.Pairs.runInitializers"
    "${scope}.Exports.Active.Example.Pairs.runInitializersZero"
    "${scope}.Exports.Active.Example.Pairs.stockReady"
    "${scope}.Exports.Active.Example.Pairs.whole"
    "${scope}.Exports.Active.Example.Pairs.complete"
    "${scope}.Exports.Active.Example.Pairs.splitTail_ok"
    "${scope}.Exports.Active.Example.Pairs.splitTail_valid"
    "${scope}.Exports.Active.Example.Pairs.relativeRows"
    "${scope}.Exports.Active.Example.Pairs.matchesExitOfTail"
    "${scope}.Exports.Active.Example.Pairs.selected"
    "${scope}.Exports.Active.Example.Pairs.nextCall"
    "${scope}.Exports.Active.Example.Pairs.consumedHeap"
    "${scope}.Exports.Active.Example.Pairs.releasedHeap"
    "${scope}.Exports.Active.Example.Pairs.cleanCaller"
    "${scope}.Exports.Active.Example.Pairs.joinCalls"
    "${scope}.Exports.Active.Example.Pairs.returnedSlot"
    "${scope}.Exports.Active.Example.Pairs.slotValid"
    "${scope}.Exports.Active.Example.Pairs.renewable"
    "${scope}.Exports.Active.Example.Pairs.cursor"
    "${scope}.Exports.Active.Example.Pairs.first"
    "${scope}.Exports.Active.Example.Pairs.unsized"
    "${scope}.Exports.Active.Example.Pairs.returnedClosed"
    "${scope}.Exports.Active.Example.Pairs.getGrant"
    "${scope}.Exports.Active.Example.Pairs.noStale"
    "${scope}.Exports.Active.Example.Pairs.outsideEvent"
    "${scope}.Exports.Active.Example.Pairs.outsideScalar"
    "${scope}.Exports.Active.Example.Pairs.outsidePrefix"
    "${scope}.Exports.Active.Example.Pairs.listedEvent"
    "${scope}.Exports.Active.Example.Pairs.replayFrame"
    "${scope}.Exports.Active.Example.Pairs.appendWrites"
    "${scope}.Exports.Active.Example.Pairs.fillWrites"
    "${scope}.Exports.Active.Example.Pairs.packetWrites"
    "${scope}.Exports.Active.Example.Pairs.inventoryWrites"
    "${scope}.Exports.Active.Example.Pairs.frameOfAgreement"
    "${scope}.Exports.Active.Example.Pairs.selectedFrame"
    "${scope}.Exports.Active.Example.Pairs.stockedInputs"
    "${scope}.Exports.Active.Example.Pairs.firstWordKept"
    "${scope}.Exports.Active.Example.Pairs.emptyReplay"
    "${scope}.Exports.Active.Example.Pairs.indexedAppend"
    "${scope}.Exports.Active.Example.Pairs.indexedExit"
    "${scope}.Exports.Active.Example.Pairs.indexedGrant"
    "${scope}.Exports.Active.Example.Pairs.indexedAt"
    "${scope}.Exports.Active.Example.Pairs.wrongCounter"
    "${scope}.Exports.Active.Example.Pairs.wrongOrigin"
    "${scope}.Exports.Active.Example.Pairs.windowStep"
    "${scope}.Exports.Active.Example.Pairs.freshAccess"
    "${scope}.Exports.Active.Example.Pairs.prefixAccess"
    "${scope}.Exports.Active.Example.Pairs.separateEvents"
    "${scope}.Exports.Active.Example.Pairs.noEventsBefore"
    "${scope}.Exports.Active.Example.Pairs.localReads"
    "${scope}.Exports.Active.Example.Pairs.canonicalRelease"
    "${scope}.Exports.Active.Example.Pairs.grantLog"
    "${scope}.Exports.Active.Example.Pairs.requested"
    "${scope}.Exports.Active.Example.Pairs.noRequest"
    "${scope}.Exports.Active.Example.Pairs.oneCall"
    "${scope}.Exports.Active.Example.Pairs.transfer"
    "${scope}.Exports.Active.Example.Pairs.Copied.prepend"
    "${scope}.Exports.Active.Example.Pairs.Copied.append"
    "${scope}.Exports.Active.Example.Pairs.copiesCons"
    "${scope}.Exports.Active.Example.Pairs.accessesAppend"
    "${scope}.Exports.Active.Example.Pairs.moveAccess"
    "${scope}.Exports.Active.Example.Pairs.exitAccess"
    "${scope}.Exports.Active.Example.Pairs.callAccess"
    "${scope}.Exports.Active.Example.Pairs.accessesCons"
    "${scope}.Exports.Active.Example.Pairs.repeated"
    "${scope}.Exports.Active.Example.Pairs.beginCalls"
    "${scope}.Exports.Active.Example.Pairs.safeCalls"
    "${scope}.Exports.Active.Example.Pairs.rejectsChangedReturn"
    "${scope}.Exports.Active.Example.Pairs.rejectsDeniedAction"
    "${scope}.Exports.Active.Example.Pairs.rejectsStaleGrant"
    "${scope}.Exports.Active.Example.Pairs.checkedReload"
    "${scope}.Exports.Active.Example.Pairs.fromRows"
    "${scope}.Exports.Active.Example.Pairs.stockFits"
    "${scope}.Exports.Active.Example.Pairs.narrow"
    "${scope}.Exports.Active.Example.Pairs.wide"
    "${scope}.Exports.Active.Example.Pairs.bothComplete"
    "${scope}.Exports.Active.Example.Pairs.Prefix.stack"
    "${scope}.Exports.Active.Example.Pairs.Prefix.indirect"
    "${scope}.Exports.Active.Example.Pairs.Prefix.putLow"
    "${scope}.Exports.Active.Example.Pairs.Prefix.fillLow"
    "${scope}.Exports.Active.Example.Pairs.Prefix.copyLow"
    "${scope}.Exports.Active.Example.Pairs.Prefix.closeLow"
    "${scope}.Exports.Active.Example.Pairs.Prefix.releaseLow"
    "${scope}.Exports.Active.Example.Pairs.invokeKeepsRoot"
    "${scope}.Exports.Active.Example.Pairs.startupBound"
    "${scope}.Exports.Active.Example.Pairs.invokeHolds"
    "${scope}.Exports.Active.Example.Pairs.invokeRead"
    "${scope}.Exports.Active.Example.Pairs.putReplay"
    "${scope}.Exports.Active.Example.Pairs.rootPutBound"
    "${scope}.Exports.Active.Example.Pairs.Requests.reservedSlot"
    "${scope}.Exports.Active.Example.Pairs.Requests.physicalSlot"
    "${scope}.Exports.Active.Example.Pairs.Requests.widen"
    "${scope}.Exports.Active.Example.Pairs.Requests.storeCopy"
    "${scope}.Exports.Active.Example.Pairs.Requests.fitsCapacity"
    "${scope}.Exports.Active.Example.Pairs.Requests.expectedFits"
    "${scope}.Exports.Active.Example.Pairs.Requests.three"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.carried"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.capacityFits"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.classified"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.initialized"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.present"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.runAll"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.inFrame"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.extend"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.validFrame"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.prove"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.matching"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.uniform"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.fromSource"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.Holds.keep"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.clear"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.newResult"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.identified"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.copiedResult"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.noMore"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.takeResult"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.appendWord"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.printedTail"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.printedCalls"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.Waiting.Delayed.selected"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.Waiting.Delayed.order"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.Waiting.Delayed.sameWords"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.propagate"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.printSource"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.numbered"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.indexedCalls"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.scheduled"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.reports"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.enabled"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.progresses"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.stationaryAppend"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.stays"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.outstanding"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.boundary"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.prefixesFrom"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.prefixes"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.tickExact"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.advanceOne"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.counted"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.reached"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.totalSteps"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.terminal"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.evaluates"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.wordSafe"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.during"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.library"
    "${scope}.Exports.Active.Example.Pairs.OmittedReturn.stillHeld"
    "${scope}.Exports.Active.Example.Pairs.OmittedReturn.appendSteps"
    "${scope}.Exports.Active.Example.Pairs.OmittedReturn.rejects"
    "${scope}.Exports.Active.Example.Pairs.Requests.Flow.reuseBoth"
    "${scope}.Exports.Active.Example.Pairs.Admission.guards"
    "${scope}.Exports.Active.Example.Pairs.Admission.initWidth"
    "${scope}.Exports.Active.Example.Pairs.Admission.separate"
    "${scope}.Exports.Active.Example.Pairs.Admission.sound"
    "${scope}.Exports.Active.Example.Pairs.Admission.startup"
    "${scope}.Exports.Active.Example.Pairs.Admission.admitted"
    "${scope}.Exports.Active.Example.Pairs.Admission.Tests.missing"
    "${scope}.Exports.Active.Example.Pairs.Admission.Tests.rejectsFinalCall")
  audit_module()

  # Tie the selected return word to all four compiler views. Use the
  # just-built inventory rules and retain the four legacy measured roots.
  set(module active_inventory)
  set(mode --active-slots)
  set(inputs ${mode} ${ACTIVE_FRAME})
  set(THEOREM "")
  foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
    list(APPEND THEOREM "${scope}.Exports.Active.Observed.${target}.measured")
  endforeach()
  audit_module()

  # Reuse the inventory rules. Every projection must prove startup
  # and each printed form must also agree with its source.
  set(module active_entry)
  set(mode --active-entry)
  set(inputs ${mode} ${ACTIVE_FRAME})
  set(THEOREM "")
  foreach(target IN ITEMS Narrow Wide Printed.Narrow Printed.Wide)
    set(view "${scope}.Exports.Active.Observed.${target}")
    list(APPEND THEOREM "${view}.measured" "${view}.fromStartup")
    if(target MATCHES "^Printed[.]")
      list(APPEND THEOREM "${view}.agrees")
    endif()
  endforeach()
  audit_module()
  set(module active_saved_entry)
  set(inputs ${mode} ${ACTIVE_SAVED_FRAME})
  audit_module()
endif()
