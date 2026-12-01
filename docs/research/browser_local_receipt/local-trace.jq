# Accept the one lexical relation implemented by the Tower overlay.
def relation:
  [.trace[]|split(" ")|select(.[1]=="ix_queue")] as $all |
  ["body_enter","receipt_lookup","lower_enter","generated","initializer","publication",
   "index_read","allocated","address_parameter","stored","local_read","scope_end"] as $order |
  [$all[]|.[0]|ltrimstr("trial.")|select(. as $tag|$order|index($tag))] as $events |
  if $events!=$order then error("missing or misordered event: "+($events|join(","))) else . end |
  ($all|map({key:(.[0]|ltrimstr("trial.")),value:.})|from_entries) as $e |
  $e.generated[4] as $declaration | $e.generated[3] as $scope |
  $e.allocated[3] as $allocation | $e.local_read[3] as $load |
  $e.receipt_lookup[3] as $initializer |
  if ([$all[]|.[2]]|unique|length)!=1 or
     [$e.publication[3],$e.index_read[3],$e.scope_end[3]]!=[$scope,$scope,$scope] or
     [$e.initializer[3],$e.allocated[4],$e.stored[4],$e.local_read[4],$e.scope_end[4]]!=[$declaration,$declaration,$declaration,$declaration,$declaration] or
     [$e.stored[5],$e.local_read[6],$e.scope_end[6]]!=[$allocation,$allocation,$allocation] or
     $e.stored[3]=="0" or $e.stored[6]=="0" or
     $e.address_parameter[3:5]!=$e.receipt_lookup[3:5] or $e.initializer[4]!=$initializer or
     $e.generated[5]!=$e.local_read[5] or $e.generated[6]!="0" or
     (any($all[];.[0]=="trial.item" and .[3:7]==[$scope,$declaration,"0","12"])|not) or
     (any($all[];.[0]=="trial.edge" and .[3:7]==[$declaration,$initializer,"2","3"])|not) or
     (any($all[];.[0]=="trial.node" and .[3:5]==[$load,$declaration])|not)
  then error("wrong owner, initializer, allocation, store or operand") else
    {owner:$e.generated[2],scope:$scope,declaration:$declaration,slot:($e.local_read[5]|tonumber),
     offset:($e.initializer[5]|tonumber),parameter:$e.receipt_lookup[-1],position:$e.generated[7],
     initializer:$initializer,allocation:$allocation,store:$e.stored[3],llvmBlock:$e.stored[6],load:$load,
     replay:$e.local_replay[5:7],rejected:$e.local_reject[5:7],next:$e.uncovered_local_slot[5:7]}
  end;
