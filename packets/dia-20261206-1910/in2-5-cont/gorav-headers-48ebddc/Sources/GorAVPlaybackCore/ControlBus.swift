// Sources/GorAVPlaybackCore/ControlBus.swift
// G5 (P24) gorav-side typed control surface + G6 (P25) presentation-receipt consumer.
// Vocabularies are taken from gor d8b677b0: ThreeDPresentationPlan (projection/engine/output/pack/enabled/aspect),
// vr180-look-set-orientation (yaw pitch fov roll ipdNudge head xyz, radians, nil = unchanged), vr180-look-set-tune
// (name, number), ThreeDEffectKey values, and the film-frame receipt fields gor validates today in
// PPController.noteFilmFrame. Pure value logic, no I/O, no clock. Linux only / Mac NOT_RUN.

